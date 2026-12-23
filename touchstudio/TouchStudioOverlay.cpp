/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "TouchStudioOverlay.h"
#include "TouchStudioController.h"
#include "TouchStudioImageProvider.h"

#include <QAction>
#include <QApplication>
#include <QDockWidget>
#include <QEvent>
#include <QGuiApplication>
#include <QInputMethod>
#include <QMdiArea>
#include <QMdiSubWindow>
#include <QMenuBar>
#include <QPainter>
#include <QPainterPath>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QRegion>
#include <QMutex>
#include <QMutexLocker>
#include <QMetaObject>
#include <QScopedValueRollback>
#include <QScreen>
#include <QScrollBar>
#include <QAbstractScrollArea>
#include <QStatusBar>
#include <QSurfaceFormat>
#include <QTabBar>
#include <QTimer>
#include <QToolBar>
#include <QUrl>
#include <QWindow>
#include <cmath>

#ifdef Q_OS_ANDROID
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
#include <QJniEnvironment>
#include <QJniObject>
#else
#include <QAndroidJniEnvironment>
#include <QAndroidJniObject>
using QJniEnvironment = QAndroidJniEnvironment;
using QJniObject = QAndroidJniObject;
#endif
#endif

#include <KisMainWindow.h>
#include <KisPart.h>
#include <KisQQuickWidget.h>
#include <KisViewManager.h>
#include <KoViewTransformStillPoint.h>
#include <KConfigGroup>
#include <KSharedConfig>
#include <kis_action.h>
#include <kis_action_manager.h>
#include <kis_canvas2.h>
#include <kis_canvas_controller.h>
#include <kis_config_notifier.h>

namespace {
// Lightweight translucent snap-zone preview highlight (zero QQmlEngine/FBO overhead)
class SnapPreviewWidget : public QWidget
{
public:
    explicit SnapPreviewWidget(QWidget *parent = nullptr)
        : QWidget(parent)
    {
        setAutoFillBackground(false);
        setAttribute(Qt::WA_TransparentForMouseEvents, true);
        setAttribute(Qt::WA_NoSystemBackground, true);
        setAttribute(Qt::WA_TranslucentBackground, true);
        setAttribute(Qt::WA_AlwaysStackOnTop, true);
        hide();
    }

protected:
    void paintEvent(QPaintEvent *) override
    {
        QPainter p(this);
        p.setRenderHint(QPainter::Antialiasing, true);
        QRectF r = rect().adjusted(1.5, 1.5, -1.5, -1.5);
        p.setBrush(QColor(61, 139, 255, 72));
        p.setPen(QPen(QColor(61, 139, 255, 225), 2.5));
        p.drawRoundedRect(r, 14.0, 14.0);
    }
};

#ifdef Q_OS_ANDROID
struct NativePinchCoalescer {
    QMutex mutex;
    bool flushScheduled {false};
    bool needsReanchor {false};
    bool hasUpdate {false};
    double reanchorMidX {0.0};
    double reanchorMidY {0.0};
    double pendingMidX {0.0};
    double pendingMidY {0.0};
    double pendingScale {1.0};
    double pendingRotDeg {0.0};
    double accumSnapRot {0.0};
    bool stillPointValid {false};
    KoViewTransformStillPoint stillPoint;
};

NativePinchCoalescer &pinchCoalescer()
{
    static NativePinchCoalescer s;
    return s;
}

void flushNativePinchOnQtThread()
{
    auto &c = pinchCoalescer();
    bool doReanchor = false;
    bool doUpdate = false;
    double rMidX = 0.0, rMidY = 0.0;
    double uMidX = 0.0, uMidY = 0.0;
    double scale = 1.0, rotDeg = 0.0;

    {
        QMutexLocker lock(&c.mutex);
        c.flushScheduled = false;
        doReanchor = c.needsReanchor;
        rMidX = c.reanchorMidX;
        rMidY = c.reanchorMidY;
        c.needsReanchor = false;

        doUpdate = c.hasUpdate;
        uMidX = c.pendingMidX;
        uMidY = c.pendingMidY;
        scale = c.pendingScale;
        rotDeg = c.pendingRotDeg;
        c.hasUpdate = false;
        c.pendingScale = 1.0;
        c.pendingRotDeg = 0.0;
    }

    KisMainWindow *mw = KisPart::instance() ? KisPart::instance()->currentMainwindow() : nullptr;
    if (!mw || !mw->activeView() || !mw->activeView()->canvasBase()) {
        return;
    }
    KisCanvas2 *canvas = mw->activeView()->canvasBase();
    QWidget *cw = canvas->canvasWidget();
    KisCanvasController *controller = static_cast<KisCanvasController *>(canvas->canvasController());
    if (!cw || !controller) {
        return;
    }

    const qreal dpr = qMax<qreal>(1.0, cw->devicePixelRatioF());
    auto mapWinPxToCanvas = [&](double px, double py) -> QPointF {
        const QPointF winLogical(px / dpr, py / dpr);
        return cw->mapFrom(mw, winLogical);
    };

    if (doReanchor || !c.stillPointValid) {
        const QPointF anchorPt = mapWinPxToCanvas(doReanchor ? rMidX : uMidX, doReanchor ? rMidY : uMidY);
        c.stillPoint = canvas->coordinatesConverter()->makeWidgetStillPoint(anchorPt);
        c.stillPointValid = true;
        c.accumSnapRot = 0.0;
    }

    if (doUpdate) {
        const QPointF curPt = mapWinPxToCanvas(uMidX, uMidY);
        KoViewTransformStillPoint adjusted = c.stillPoint;
        adjusted.second = curPt;

        const qreal clampedScale = qBound<qreal>(0.25, scale, 4.0);
        const qreal newZoom = canvas->viewConverter()->zoom() * clampedScale;
        controller->setZoom(KoZoomMode::ZOOM_CONSTANT, newZoom, adjusted);

        if (!qFuzzyIsNull(rotDeg)) {
            const qreal postAngle = controller->rotation() + rotDeg;
            const qreal snapDelta = (postAngle < 0.0)
                ? (std::fmod(postAngle - 2.0, 45.0) + 2.0)
                : (std::fmod(postAngle + 2.0, 45.0) - 2.0);
            qreal appliedRot = rotDeg;
            if (std::abs(snapDelta) <= 2.0 && std::abs(c.accumSnapRot) <= 2.0) {
                c.accumSnapRot += rotDeg;
                appliedRot = rotDeg - snapDelta;
            } else {
                appliedRot = rotDeg + c.accumSnapRot;
                c.accumSnapRot = 0.0;
            }
            if (!qFuzzyIsNull(appliedRot)) {
                controller->rotateCanvas(appliedRot, adjusted);
            }
        }
    }
}

void JNICALL nativeOnPinchCallback(JNIEnv *env,
                                   jobject obj,
                                   jint phase,
                                   jdouble midX,
                                   jdouble midY,
                                   jdouble scaleDelta,
                                   jdouble rotDeg)
{
    Q_UNUSED(env);
    Q_UNUSED(obj);

    constexpr int PHASE_BEGIN = 0;
    constexpr int PHASE_UPDATE = 1;
    constexpr int PHASE_REANCHOR = 2;
    constexpr int PHASE_END = 3;
    constexpr int PHASE_TAP_UNDO = 4;
    constexpr int PHASE_TAP_REDO = 5;

    if (!qApp) {
        return;
    }

    if (phase == PHASE_TAP_UNDO || phase == PHASE_TAP_REDO) {
        const QString actionName = (phase == PHASE_TAP_UNDO)
            ? QStringLiteral("edit_undo")
            : QStringLiteral("edit_redo");
        QMetaObject::invokeMethod(qApp, [actionName]() {
            KisMainWindow *mw = KisPart::instance() ? KisPart::instance()->currentMainwindow() : nullptr;
            if (mw && mw->viewManager() && mw->viewManager()->actionManager()) {
                if (KisAction *act = mw->viewManager()->actionManager()->actionByName(actionName)) {
                    act->trigger();
                }
            }
        }, Qt::QueuedConnection);
        return;
    }

    auto &c = pinchCoalescer();
    bool schedule = false;
    {
        QMutexLocker lock(&c.mutex);
        if (phase == PHASE_BEGIN || phase == PHASE_REANCHOR) {
            c.needsReanchor = true;
            c.reanchorMidX = midX;
            c.reanchorMidY = midY;
            c.pendingScale = 1.0;
            c.pendingRotDeg = 0.0;
            c.hasUpdate = false;
            if (!c.flushScheduled) {
                c.flushScheduled = true;
                schedule = true;
            }
        } else if (phase == PHASE_UPDATE) {
            c.pendingScale *= scaleDelta;
            c.pendingRotDeg += rotDeg;
            c.pendingMidX = midX;
            c.pendingMidY = midY;
            c.hasUpdate = true;
            if (!c.flushScheduled) {
                c.flushScheduled = true;
                schedule = true;
            }
        } else if (phase == PHASE_END) {
            c.stillPointValid = false;
            c.hasUpdate = false;
            c.pendingScale = 1.0;
            c.pendingRotDeg = 0.0;
        }
    }

    if (schedule) {
        QMetaObject::invokeMethod(qApp, []() {
            flushNativePinchOnQtThread();
        }, Qt::QueuedConnection);
    }
}

void ensureNativePinchJniRegistered()
{
    static bool sRegistered = false;
    if (sRegistered) {
        return;
    }
    static const JNINativeMethod kMethods[] = {
        {"onNativePinch", "(IDDDD)V", reinterpret_cast<void *>(&nativeOnPinchCallback)}
    };
    QJniEnvironment env;
    if (env.registerNativeMethods("org/krita/android/JNIWrappers",
                                  kMethods,
                                  sizeof(kMethods) / sizeof(kMethods[0]))) {
        sRegistered = true;
    }
}
#endif
} // namespace

TouchStudioOverlay::TouchStudioOverlay(KisViewManager *viewManager,
                                       TouchStudioController *controller,
                                       QObject *parent)
    : QObject(parent)
    , m_viewManager(viewManager)
    , m_mainWindow(viewManager ? viewManager->mainWindow() : nullptr)
    , m_controller(controller)
{
    if (m_mainWindow) {
        m_mainWindow->installEventFilter(this);
        connect(m_mainWindow, &KisMainWindow::activeViewChanged,
                this, [this]() {
                    applyState();
                    // Re-enforce after Krita finishes post-activation toolbar/docker layout
                    QTimer::singleShot(150, this, &TouchStudioOverlay::applyState);
                });
    }

    if (m_controller) {
        connect(m_controller, &TouchStudioController::touchStudioEnabledChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::hudVisibleChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::leftHandedChanged,
                this, &TouchStudioOverlay::updateGeometry);
        connect(m_controller, &TouchStudioController::toolbarLayoutChanged,
                this, &TouchStudioOverlay::updateGeometry);
        connect(m_controller, &TouchStudioController::snapPreviewChanged,
                this, &TouchStudioOverlay::updateGeometry);
        connect(m_controller, &TouchStudioController::activePopoverChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::activeToolChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::animationAssistVisibleChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::toolOptionsVisibleChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::uiRepaintRequested,
                this, [this]() {
                    if (m_galleryHome && m_galleryHome->isVisible()) {
                        m_galleryHome->update();
                    }
                    if (m_popoverHost && m_popoverHost->isVisible()) {
                        m_popoverHost->update();
                    }
                    if (m_mainWindow) {
                        m_mainWindow->update();
                    }
                });
    }

    // Re-apply HUD geometry, re-sync QQuickWidget surfaces & Android edge-exclusion cleanly after resume
    if (auto *app = qobject_cast<QApplication *>(QCoreApplication::instance())) {
        app->installEventFilter(this);
        connect(app, &QGuiApplication::applicationStateChanged,
                this, [this](Qt::ApplicationState state) {
                    if (state == Qt::ApplicationActive) {
                        QTimer::singleShot(150, this, &TouchStudioOverlay::refreshOverlaysAfterResume);
                        QTimer::singleShot(450, this, &TouchStudioOverlay::refreshOverlaysAfterResume);
                    }
                });
        if (QInputMethod *im = QGuiApplication::inputMethod()) {
            connect(im, &QInputMethod::visibleChanged, this, [this, im]() {
                if (!im->isVisible() && m_controller && m_controller->touchStudioEnabled()) {
                    QTimer::singleShot(80, this, [this]() {
                        reapplyAndroidFullScreen();
                        updateGeometry();
                    });
                }
            });
        }
    }

    // Apply synchronously BEFORE KisMainWindow::show() paints frame 1 so Desktop UI never flashes!
    applyState();
    QTimer::singleShot(0, this, &TouchStudioOverlay::applyState);
    QTimer::singleShot(250, this, &TouchStudioOverlay::applyState);
}

TouchStudioOverlay::~TouchStudioOverlay()
{
    updateAndroidEdgeExclusion(QRect());
    if (m_chromeHidden) {
        restoreDesktopChrome();
    }
}

KisQQuickWidget *TouchStudioOverlay::createOverlayWidget(const QUrl &qmlUrl, bool opaque, bool allowFocus)
{
    auto *w = new KisQQuickWidget(m_mainWindow);
    if (!opaque) {
        // Prevent KisQQuickWidget::updatePaletteFromConfig from resetting clearColor to opaque gray
        disconnect(KisConfigNotifier::instance(), SIGNAL(signalColorThemeChanged(QString)),
                   w, SLOT(updatePaletteFromConfig()));
        w->setAutoFillBackground(false);
        w->setAttribute(Qt::WA_NoSystemBackground, true);
        w->setAttribute(Qt::WA_OpaquePaintEvent, false);
        w->setAttribute(Qt::WA_TranslucentBackground, true);
        QSurfaceFormat fmt = w->format();
        fmt.setAlphaBufferSize(8);
        w->setFormat(fmt);
        w->setClearColor(Qt::transparent);
    } else {
        w->setClearColor(QColor(QStringLiteral("#111116")));
    }
    // Always stack QQuickWidget on top so Qt 6 Android flushes live 60fps QML frames (e.g. GalleryHome scroll)
    w->setAttribute(Qt::WA_AlwaysStackOnTop, true);
    w->setFocusPolicy((opaque || allowFocus) ? Qt::StrongFocus : Qt::NoFocus);
    w->engine()->addImageProvider(QStringLiteral("touchstudio"),
                                  new TouchStudioImageProvider(m_controller));
    w->rootContext()->setContextProperty(QStringLiteral("touchStudio"), m_controller);
    w->setSource(qmlUrl);
    if (QQuickWindow *qw = w->quickWindow()) {
        QPointer<KisQQuickWidget> wGuard(w);
        QPointer<KisMainWindow> mwGuard(m_mainWindow);
        connect(qw, &QQuickWindow::afterAnimating, w, [wGuard, mwGuard]() {
            if (wGuard && wGuard->isVisible()) {
                wGuard->update();
                if (mwGuard) {
                    mwGuard->update();
                }
            }
        });
    }
    w->hide();
    return w;
}

void TouchStudioOverlay::ensureWidgetsCreated()
{
    if (!m_mainWindow || m_topBar) {
        return;
    }
    m_galleryHome = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/GalleryHome.qml")), true, true);
    m_modeSwitchPill = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/ModeSwitchPill.qml")), false, false);
    m_topBar = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/TopBar.qml")), false, false);
    m_sideBar = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/BottomUndoPill.qml")), false, false);
    // Single shared popover host (cuts QQuickWidget/QQmlEngine/GL FBO count from 17 to 8!)
    m_popoverHost = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/PopoverHost.qml")), false, true);
    m_contextToolBar = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/ContextToolBar.qml")), false, false);
    m_animationBar = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/AnimationBar.qml")), false, false);
    m_restorePill = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/RestorePill.qml")), false, false);
    m_snapPreview = new SnapPreviewWidget(m_mainWindow);
}

QWidget *TouchStudioOverlay::activePopoverWidget() const
{
    if (!m_controller || m_controller->activePopover().isEmpty()) {
        return nullptr;
    }
    return m_popoverHost;
}

void TouchStudioOverlay::repaintCanvasBehindOverlay()
{
    if (m_viewManager && m_viewManager->canvasBase()) {
        if (QWidget *cw = m_viewManager->canvasBase()->canvasWidget()) {
            cw->update();
        }
    }
    if (m_mainWindow) {
        m_mainWindow->update();
    }
}

bool TouchStudioOverlay::eventFilter(QObject *watched, QEvent *event)
{
    if (watched == m_mainWindow) {
        if (event->type() == QEvent::Resize || event->type() == QEvent::Show) {
            if (event->type() == QEvent::Show && m_controller && m_controller->touchStudioEnabled()) {
                enforceDesktopChromeHidden();
                if (m_galleryHome && !m_mainWindow->activeView()) {
                    m_galleryHome->show();
                    m_galleryHome->raise();
                }
            }
            updateGeometry();
        }
    }

    // Bulletproof Desktop Chrome Lockdown: prevent Krita actions (e.g. flatten_image,
    // node switches, focus changes) from ever re-showing desktop chrome in Tablet Mode!
    if (m_controller && m_controller->touchStudioEnabled() && m_mainWindow
        && (event->type() == QEvent::Show || event->type() == QEvent::ShowToParent)) {
        if (QWidget *w = qobject_cast<QWidget *>(watched)) {
            if (w->window() == m_mainWindow) {
                bool isDesktopChrome = false;
                if (qobject_cast<QMenuBar *>(w) || qobject_cast<QStatusBar *>(w) || qobject_cast<QToolBar *>(w)) {
                    isDesktopChrome = true;
                } else if (auto *dock = qobject_cast<QDockWidget *>(w)) {
                    const bool allowToolOpts = m_controller->toolOptionsVisible()
                                               && m_controller->hudVisible()
                                               && dock->objectName() == QLatin1String("sharedtooldocker");
                    isDesktopChrome = !allowToolOpts;
                } else if (qobject_cast<QTabBar *>(w) && qobject_cast<QMdiArea *>(w->parentWidget())) {
                    isDesktopChrome = true;
                } else if (w->inherits("KisSelectionActionsPanel")) {
                    isDesktopChrome = true;
                }
                if (isDesktopChrome) {
                    QPointer<QWidget> guard(w);
                    QTimer::singleShot(0, this, [guard]() {
                        if (guard) {
                            guard->hide();
                        }
                    });
                    return true;
                }
            }
        }
    }

    // Tap-outside-to-dismiss active popover without painting on the canvas
    if (m_controller && !m_controller->activePopover().isEmpty()
        && (event->type() == QEvent::MouseButtonPress || event->type() == QEvent::TouchBegin)) {
        if (QWidget *popW = activePopoverWidget()) {
            if (popW->isVisible()) {
                QWidget *targetWidget = qobject_cast<QWidget *>(watched);
                auto isInsideAnyHud = [&](QWidget *w) -> bool {
                    for (QWidget *cur = w; cur != nullptr; cur = cur->parentWidget()) {
                        if (cur == popW || cur == m_topBar || cur == m_sideBar
                            || cur == m_modeSwitchPill || cur == m_galleryHome) {
                            return true;
                        }
                    }
                    return false;
                };
                if (targetWidget && !isInsideAnyHud(targetWidget)) {
                    m_controller->closePopover();
                    if (m_mainWindow) {
                        m_mainWindow->setFocus();
                    }
                    return true;
                }
            }
        }
    }

    return QObject::eventFilter(watched, event);
}

void TouchStudioOverlay::reapplyAndroidFullScreen()
{
#ifdef Q_OS_ANDROID
    QJniObject::callStaticMethod<void>(
        "org/krita/android/MainActivity",
        "reapplyFullScreen",
        "()V");
#endif
}

void TouchStudioOverlay::updateAndroidNativePinch(bool enabled)
{
#ifdef Q_OS_ANDROID
    if (enabled) {
        ensureNativePinchJniRegistered();
    }
    QJniObject::callStaticMethod<void>(
        "org/krita/android/MainActivity",
        "setNativePinchEnabled",
        "(Z)V",
        static_cast<jboolean>(enabled));
#else
    Q_UNUSED(enabled);
#endif
}

void TouchStudioOverlay::refreshOverlaysAfterResume()
{
    applyState();
    // On Android Qt 6, switching apps via system gesture can leave a QQuickWidget's
    // MouseArea stuck holding the mouse grab (button frozen pressed/unresponsive while
    // canvas still draws). Explicitly release any stuck grabber and re-raise cleanly!
    KisQQuickWidget *overlays[] = {
        m_galleryHome,
        m_modeSwitchPill,
        m_topBar,
        m_sideBar,
        m_contextToolBar,
        m_animationBar,
        m_restorePill,
        m_popoverHost
    };
    for (KisQQuickWidget *w : overlays) {
        if (w && w->isVisible()) {
            if (QQuickWindow *qw = w->quickWindow()) {
                if (QQuickItem *grabber = qw->mouseGrabberItem()) {
                    grabber->ungrabMouse();
                }
            }
            QEvent ungrab(QEvent::UngrabMouse);
            QCoreApplication::sendEvent(w, &ungrab);
            w->raise();
            w->update();
        }
    }
    repaintCanvasBehindOverlay();
}

void TouchStudioOverlay::setKritaCanvasOnly(bool on)
{
    if (!m_viewManager || !m_viewManager->actionManager()) {
        return;
    }
    if (QAction *act = m_viewManager->actionManager()->actionByName(QStringLiteral("view_show_canvas_only"))) {
        if (act->isChecked() != on) {
            act->trigger();
        }
    }
}

void TouchStudioOverlay::enforceDesktopChromeHidden()
{
    if (!m_mainWindow) {
        return;
    }
    // Capture initial desktop chrome visibility BEFORE the very first hide so Desktop Mode restores cleanly.
    // Note: applyState() runs before KisMainWindow::show(), where isVisible() is false even for widgets
    // that will be shown! Use !isHidden() so Desktop Mode restores menus, status bar, toolbars & dockers!
    if (!m_chromeHidden) {
        if (QMenuBar *mb = m_mainWindow->menuBar()) {
            m_savedMenuBarVisible = !mb->isHidden();
        }
        if (QStatusBar *sb = m_mainWindow->statusBar()) {
            m_savedStatusBarVisible = !sb->isHidden();
        }
        m_savedToolBars.clear();
        const auto toolBars = m_mainWindow->findChildren<QToolBar *>();
        for (QToolBar *tb : toolBars) {
            m_savedToolBars.append({tb, !tb->isHidden()});
        }
        m_savedDocks.clear();
        const auto docks = m_mainWindow->dockWidgets();
        for (QDockWidget *dock : docks) {
            m_savedDocks.append({dock, !dock->isHidden()});
        }
        m_chromeHidden = true;
    }
    if (QMenuBar *mb = m_mainWindow->menuBar()) {
        mb->hide();
    }
    if (QStatusBar *sb = m_mainWindow->statusBar()) {
        sb->hide();
    }
    const auto toolBars = m_mainWindow->findChildren<QToolBar *>();
    for (QToolBar *tb : toolBars) {
        tb->hide();
    }
    const bool showToolOptions = m_controller && m_controller->touchStudioEnabled()
                                 && m_controller->hudVisible() && m_controller->toolOptionsVisible();
    const auto docks = m_mainWindow->dockWidgets();
    for (QDockWidget *dock : docks) {
        if (showToolOptions && dock->objectName() == QLatin1String("sharedtooldocker")) {
            if (dock->isFloating()) {
                dock->setFloating(false);
            }
            // Clear top bar so Tool Options header & first sliders are never clipped behind TopBar!
            const bool topDocked = (m_controller && m_controller->dockEdge() == QStringLiteral("top"));
            dock->setContentsMargins(0, topDocked ? 68 : 8, 0, 8);
            dock->show();
        } else {
            dock->setContentsMargins(0, 0, 0, 0);
            dock->hide();
        }
    }
    // Hide QMdiArea tab bar & canvas scrollbars so Tablet Mode canvas is 100% edge-to-edge
    if (QMdiArea *mdi = m_mainWindow->findChild<QMdiArea *>()) {
        if (mdi->viewMode() != QMdiArea::TabbedView) {
            mdi->setViewMode(QMdiArea::TabbedView);
        }
        const auto tabBars = mdi->findChildren<QTabBar *>();
        for (QTabBar *tb : tabBars) {
            tb->hide();
        }
        const auto scrollAreas = mdi->findChildren<QAbstractScrollArea *>();
        for (QAbstractScrollArea *sa : scrollAreas) {
            sa->setHorizontalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
            sa->setVerticalScrollBarPolicy(Qt::ScrollBarAlwaysOff);
        }
    }
}

void TouchStudioOverlay::hideDesktopChrome()
{
    if (!m_mainWindow) {
        return;
    }

    if (!m_chromeHidden) {
        if (QMenuBar *mb = m_mainWindow->menuBar()) {
            m_savedMenuBarVisible = !mb->isHidden();
        }
        if (QStatusBar *sb = m_mainWindow->statusBar()) {
            m_savedStatusBarVisible = !sb->isHidden();
        }

        m_savedToolBars.clear();
        const auto toolBars = m_mainWindow->findChildren<QToolBar *>();
        for (QToolBar *tb : toolBars) {
            m_savedToolBars.append({tb, !tb->isHidden()});
        }

        m_savedDocks.clear();
        const auto docks = m_mainWindow->dockWidgets();
        for (QDockWidget *dock : docks) {
            m_savedDocks.append({dock, !dock->isHidden()});
        }
        m_chromeHidden = true;
    }

    enforceDesktopChromeHidden();
    reapplyAndroidFullScreen();
}

void TouchStudioOverlay::restoreDesktopChrome()
{
    if (!m_mainWindow) {
        return;
    }

    // Clear m_chromeHidden first so Desktop Chrome Lockdown eventFilter does not re-hide restored widgets!
    m_chromeHidden = false;

    // Heal any persisted CanvasOnlyActive / MenuBar=Disabled / StatusBar=Disabled left in kritarc
    // by earlier builds so upgrading users get full Krita Desktop menus, toolbars & dockers immediately!
    {
        KSharedConfigPtr cfg = KSharedConfig::openConfig();
        cfg->group(QString()).writeEntry("CanvasOnlyActive", false);
        KConfigGroup mwGrp = cfg->group(QStringLiteral("MainWindow"));
        mwGrp.writeEntry("MenuBar", "Enabled");
        mwGrp.writeEntry("StatusBar", "Enabled");
    }

    if (m_viewManager && m_viewManager->actionManager()) {
        if (QAction *act = m_viewManager->actionManager()->actionByName(QStringLiteral("view_show_canvas_only"))) {
            if (act->isChecked()) {
                act->trigger();
            }
        }
        if (QAction *mbAct = m_viewManager->actionManager()->actionByName(QStringLiteral("options_show_menubar"))) {
            if (!mbAct->isChecked()) {
                mbAct->setChecked(true);
            }
        }
        if (QAction *dockAct = m_viewManager->actionManager()->actionByName(QStringLiteral("view_toggledockers"))) {
            if (!dockAct->isChecked()) {
                dockAct->trigger();
            }
        }
    }

    auto showDesktopWidgets = [this]() {
        if (!m_mainWindow || (m_controller && m_controller->touchStudioEnabled())) {
            return;
        }
        if (QMenuBar *mb = m_mainWindow->menuBar()) {
            mb->setVisible(true);
            mb->show();
        }
        if (QStatusBar *sb = m_mainWindow->statusBar()) {
            sb->setVisible(true);
            sb->show();
        }

        bool anyToolBarShown = false;
        for (const auto &entry : qAsConst(m_savedToolBars)) {
            if (entry.first && entry.second) {
                entry.first->setVisible(true);
                anyToolBarShown = true;
            }
        }
        if (!anyToolBarShown) {
            const auto toolBars = m_mainWindow->findChildren<QToolBar *>();
            for (QToolBar *tb : toolBars) {
                const QString name = tb->objectName();
                if (name == QLatin1String("mainToolBar")
                    || name == QLatin1String("BrushesAndStuff")
                    || name == QLatin1String("editToolBar")
                    || name.isEmpty()) {
                    tb->setVisible(true);
                }
            }
        }

        bool anyDockShown = false;
        for (const auto &entry : qAsConst(m_savedDocks)) {
            if (entry.first && entry.second) {
                entry.first->setVisible(true);
                anyDockShown = true;
            }
        }
        if (!anyDockShown) {
            const auto docks = m_mainWindow->dockWidgets();
            for (QDockWidget *dock : docks) {
                dock->setContentsMargins(0, 0, 0, 0);
                const QString name = dock->objectName();
                if (name == QLatin1String("ToolBox")
                    || name == QLatin1String("KisLayerBox")
                    || name == QLatin1String("ColorSelectorNg")
                    || name == QLatin1String("PresetDocker")
                    || name == QLatin1String("sharedtooldocker")) {
                    dock->setVisible(true);
                }
            }
        } else {
            const auto docks = m_mainWindow->dockWidgets();
            for (QDockWidget *dock : docks) {
                dock->setContentsMargins(0, 0, 0, 0);
            }
        }

        if (QMdiArea *mdi = m_mainWindow->findChild<QMdiArea *>()) {
            const auto tabBars = mdi->findChildren<QTabBar *>();
            for (QTabBar *tb : tabBars) {
                tb->show();
            }
            const auto scrollAreas = mdi->findChildren<QAbstractScrollArea *>();
            for (QAbstractScrollArea *sa : scrollAreas) {
                sa->setHorizontalScrollBarPolicy(Qt::ScrollBarAsNeeded);
                sa->setVerticalScrollBarPolicy(Qt::ScrollBarAsNeeded);
            }
        }

        m_mainWindow->updateGeometry();
        m_mainWindow->update();
    };

    showDesktopWidgets();
    QTimer::singleShot(100, this, showDesktopWidgets);
}

void TouchStudioOverlay::applyState()
{
    if (!m_mainWindow || !m_controller || m_inApplyState) {
        return;
    }
    QScopedValueRollback<bool> reentrancyGuard(m_inApplyState, true);

    ensureWidgetsCreated();

    const bool hasCanvas = (m_mainWindow->activeView() != nullptr);
    const bool enabled = m_controller->touchStudioEnabled();
    const bool nativePinchOk = hasCanvas && (!enabled || m_controller->activePopover().isEmpty());
    updateAndroidNativePinch(nativePinchOk);

    // Case 1: Desktop Mode — keep universal Menu button + Main Menu popover available everywhere
    if (!enabled) {
        m_galleryHome->hide();
        m_topBar->hide();
        m_sideBar->hide();
        m_contextToolBar->hide();
        m_animationBar->hide();
        m_restorePill->hide();
        updateAndroidEdgeExclusion(QRect());

        if (m_chromeHidden) {
            restoreDesktopChrome();
        }

        m_modeSwitchPill->show();
        m_modeSwitchPill->raise();

        const bool menuOpen = (m_controller->activePopover() == QStringLiteral("wrench"));
        updateGeometry();
        m_popoverHost->setVisible(menuOpen);
        if (menuOpen) {
            m_popoverHost->raise();
            m_popoverHost->update();
        }
        return;
    }

    // Case 2: Tablet Mode — First Screen (Gallery Home, no open canvas)
    // Hide desktop chrome behind GalleryHome too so starting a new canvas NEVER flashes old UI!
    if (!hasCanvas) {
        enforceDesktopChromeHidden();
        m_modeSwitchPill->hide();
        m_topBar->hide();
        m_sideBar->hide();
        m_contextToolBar->hide();
        m_animationBar->hide();
        m_restorePill->hide();
        updateAndroidEdgeExclusion(QRect());

        m_controller->refreshRecentDocuments();
        m_controller->refreshRecoverableAutosaves();

        m_galleryHome->show();
        m_galleryHome->raise();

        const bool menuOpen = (m_controller->activePopover() == QStringLiteral("wrench"));
        updateGeometry();
        m_popoverHost->setVisible(menuOpen);
        if (menuOpen) {
            m_popoverHost->raise();
            m_popoverHost->update();
        }
        return;
    }

    // Case 3: Tablet Mode — Active Canvas (Pure edge-to-edge canvas + floating HUD)
    // CRITICAL: Keep m_galleryHome covering the window as a dark curtain UNTIL desktop chrome
    // is completely hidden and Mobile HUD is positioned — eliminates old-UI flash on new canvas!
    const bool wasOnGallery = m_galleryHome->isVisible();
    if (wasOnGallery) {
        m_galleryHome->raise();
    }
    m_modeSwitchPill->hide();
    hideDesktopChrome();
    m_controller->syncFromResourceProvider();

    const bool hud = m_controller->hudVisible();
    const QString pop = m_controller->activePopover();
    const QString tool = m_controller->activeTool();
    const bool showContextBar = hud && (tool == QStringLiteral("selection")
                                        || tool == QStringLiteral("transform")
                                        || tool == QStringLiteral("fill")
                                        || tool == QStringLiteral("enclose_fill")
                                        || tool == QStringLiteral("gradient")
                                        || tool == QStringLiteral("shape")
                                        || tool == QStringLiteral("smart_patch")
                                        || tool == QStringLiteral("crop")
                                        || tool == QStringLiteral("multibrush")
                                        || tool == QStringLiteral("assistant")
                                        || tool == QStringLiteral("reference")
                                        || tool == QStringLiteral("text"));
    const bool showAnimBar = hud && m_controller->animationAssistVisible();
    const bool showPopover = hud && !pop.isEmpty();

    // Position widgets BEFORE showing/raising so Qt 6 QQuickWidget FBOs initialize at exact final size!
    updateGeometry();

    m_topBar->setVisible(hud);
    m_sideBar->setVisible(hud);
    m_popoverHost->setVisible(showPopover);
    m_contextToolBar->setVisible(showContextBar);
    m_animationBar->setVisible(showAnimBar);
    m_restorePill->setVisible(!hud);

    if (hud) {
        m_topBar->raise();
        m_sideBar->raise();
        if (m_contextToolBar->isVisible()) m_contextToolBar->raise();
        if (m_animationBar->isVisible()) m_animationBar->raise();
        if (showPopover) {
            m_popoverHost->raise();
            m_popoverHost->update();
        }
    } else {
        m_restorePill->raise();
    }

    repaintCanvasBehindOverlay();

    if (wasOnGallery) {
        // Keep dark Gallery curtain up briefly while Krita finishes initial canvas layout, then reveal cleanly
        m_galleryHome->raise();
        QTimer::singleShot(80, this, [this]() {
            if (m_mainWindow && m_mainWindow->activeView() && m_controller && m_controller->touchStudioEnabled()) {
                enforceDesktopChromeHidden();
                if (m_galleryHome) {
                    m_galleryHome->hide();
                }
                if (m_controller->hudVisible()) {
                    if (m_topBar) m_topBar->raise();
                    if (m_sideBar) m_sideBar->raise();
                }
            }
        });
    } else if (m_galleryHome->isVisible()) {
        m_galleryHome->hide();
    }
}

void TouchStudioOverlay::updateGeometry()
{
    if (!m_mainWindow || !m_topBar || !m_controller) {
        return;
    }

    const int W = m_mainWindow->width();
    const int H = m_mainWindow->height();
    if (W <= 0 || H <= 0) {
        return;
    }

    m_galleryHome->setGeometry(0, 0, W, H);

    const bool compact = (W < 680);
    const bool ultraCompact = (W < 460);
    const int margin = compact ? 8 : 12;
    // Keep bottom-anchored HUD controls comfortably above Android's bottom gesture bar
    // so Android's bottom swipe-left/right recent-apps gesture is NEVER blocked!
    const int bottomSafeMargin = compact ? 28 : 18;

    // In Desktop Mode, sit cleanly inside the empty top-right of QMenuBar (zero toolbar overlap)
    m_modeSwitchPill->setGeometry(qMax(margin, W - 96 - margin), 2, 96, 28);

    const QString edge = m_controller->dockEdge();
    const bool dockLeft = (edge == QStringLiteral("left"));
    const bool dockRight = (edge == QStringLiteral("right"));
    const bool dockBottom = (edge == QStringLiteral("bottom"));
    const bool dockFloat = (edge == QStringLiteral("float"));
    const bool dockVertical = dockLeft || dockRight || (dockFloat && m_controller->floatVertical());

    const int topBarH = compact ? 48 : 54;
    const int sideDockW = compact ? 52 : 58;
    const int animH = compact ? 52 : 58;
    const int topBarW = qMax(240, W - margin * 2);
    const int floatW = qMax(240, W - margin * 4);
    const int floatH = qMin(460, qMax(260, H - margin * 4 - bottomSafeMargin));
    const int baseDockY = dockBottom ? (H - topBarH - bottomSafeMargin) : margin;
    const int topBarY = qBound(margin, baseDockY + m_controller->topBarOffsetY(), qMax(margin, H - topBarH - bottomSafeMargin));

    QRect dockRect;
    if (dockFloat) {
        const int fw = m_controller->floatVertical() ? sideDockW : floatW;
        const int fh = m_controller->floatVertical() ? floatH : topBarH;
        const int fx = qBound(margin, m_controller->topBarOffsetX(), qMax(margin, W - fw - margin));
        const int fy = qBound(margin, m_controller->topBarOffsetY(), qMax(margin, H - fh - bottomSafeMargin));
        dockRect = QRect(fx, fy, fw, fh);
    } else if (dockLeft) {
        const int dockH = qMax(200, H - margin - bottomSafeMargin - (m_controller->animationAssistVisible() ? (animH + margin) : 0));
        dockRect = QRect(margin, margin, sideDockW, dockH);
    } else if (dockRight) {
        const int dockH = qMax(200, H - margin - bottomSafeMargin - (m_controller->animationAssistVisible() ? (animH + margin) : 0));
        dockRect = QRect(W - sideDockW - margin, margin, sideDockW, dockH);
    } else {
        dockRect = QRect(margin, topBarY, topBarW, topBarH);
    }
    m_topBar->setGeometry(dockRect);

    // Live edge-snap preview highlight while dragging floating toolbar near an edge
    if (m_snapPreview) {
        const QString snapEdge = (m_controller->touchStudioEnabled() && m_controller->hudVisible())
                                     ? m_controller->snapPreviewEdge()
                                     : QString();
        if (snapEdge.isEmpty()) {
            m_snapPreview->hide();
        } else {
            const int dockH = qMax(200, H - margin - bottomSafeMargin - (m_controller->animationAssistVisible() ? (animH + margin) : 0));
            QRect previewRect;
            if (snapEdge == QStringLiteral("top")) {
                previewRect = QRect(margin, margin, topBarW, topBarH);
            } else if (snapEdge == QStringLiteral("bottom")) {
                previewRect = QRect(margin, H - topBarH - bottomSafeMargin, topBarW, topBarH);
            } else if (snapEdge == QStringLiteral("left")) {
                previewRect = QRect(margin, margin, sideDockW, dockH);
            } else if (snapEdge == QStringLiteral("right")) {
                previewRect = QRect(W - sideDockW - margin, margin, sideDockW, dockH);
            }
            m_snapPreview->setGeometry(previewRect);
            m_snapPreview->show();
            m_snapPreview->raise();
            m_topBar->raise();
            m_snapPreview->update();
        }
    }

    // Compact floating Undo / Redo / History / Radial pill (draggable anywhere, above Android gesture bar!)
    const int pillW = 212;
    const int pillH = compact ? 42 : 44;
    const int bottomStackY = m_controller->animationAssistVisible()
                                 ? (H - animH - bottomSafeMargin - margin - pillH)
                                 : (dockBottom
                                        ? (dockRect.top() - margin - pillH)
                                        : (H - pillH - bottomSafeMargin));
    const int leftSafe = dockLeft ? (dockRect.right() + margin) : margin;
    const int rightSafe = dockRight ? (dockRect.left() - pillW - margin) : (W - pillW - margin);
    const int basePillX = m_controller->leftHanded() ? qMax(margin, rightSafe) : qMin(W - pillW - margin, leftSafe);
    const int sideX = qBound(margin, basePillX + m_controller->sideBarOffsetX(), qMax(margin, W - pillW - margin));
    const int sideY = qBound(margin, bottomStackY + m_controller->sideBarOffsetY(), qMax(margin, H - pillH - bottomSafeMargin));
    const QRect sideRect(sideX, sideY, pillW, pillH);
    m_sideBar->setGeometry(sideRect);

    // Compute popover anchor region strictly clamped inside screen bounds for top/bottom/left/right docks
    int popLeftMin = margin;
    int popRightMax = W - margin;
    int popTop = margin;
    int popBottomMax = H - bottomSafeMargin;
    if (dockLeft) {
        popLeftMin = dockRect.right() + 8;
    } else if (dockRight) {
        popRightMax = dockRect.left() - 8;
    } else {
        const int spaceBelow = (H - bottomSafeMargin) - (dockRect.bottom() + 6);
        const int spaceAbove = dockRect.top() - 6 - margin;
        if (!dockBottom && (spaceBelow >= 220 || spaceBelow >= spaceAbove)) {
            popTop = dockRect.bottom() + 6;
        } else {
            popTop = margin;
            popBottomMax = qMax(margin + 180, dockRect.top() - 6);
        }
    }
    const int maxPopW = qMax(220, popRightMax - popLeftMin);
    const int maxPopH = qMax(180, popBottomMax - popTop);

    auto calcPopRect = [&](int prefW, int prefH, bool alignRight) -> QRect {
        const int pw = qMin(prefW, maxPopW);
        const int ph = qMin(prefH, maxPopH);
        int px = alignRight ? (popRightMax - pw) : popLeftMin;
        if (dockLeft) {
            px = popLeftMin;
        } else if (dockRight) {
            px = popRightMax - pw;
        }
        px = qBound(popLeftMin, px, qMax(popLeftMin, popRightMax - pw));
        const int py = (dockBottom || popBottomMax < H - bottomSafeMargin)
                           ? qMax(popTop, popBottomMax - ph)
                           : qBound(popTop, popTop, qMax(popTop, popBottomMax - ph));
        return QRect(px, py, pw, ph);
    };

    // Position the single shared popover host to match the active popover
    const QString pop = m_controller->activePopover();
    QRect popRect = calcPopRect(compact ? maxPopW : 310, qBound(280, int(H * 0.72), 480), false);
    if (pop == QStringLiteral("wrench")) {
        const int wrenchH = qBound(280, int(H * 0.72), 480);
        if (!m_controller->touchStudioEnabled()) {
            const int dw = qMin(310, qMax(220, W - margin * 2));
            const int dh = qMin(wrenchH, qMax(180, H - 44 - margin));
            popRect = QRect(qMax(margin, W - dw - margin), 36, dw, dh);
        } else {
            popRect = calcPopRect(compact ? maxPopW : 310, wrenchH, false);
        }
    } else if (pop == QStringLiteral("tools")) {
        popRect = calcPopRect(compact ? maxPopW : 340, qBound(300, int(H * 0.76), 540), false);
    } else if (pop == QStringLiteral("size")) {
        popRect = calcPopRect(310, 132, true);
    } else if (pop == QStringLiteral("opacity")) {
        popRect = calcPopRect(310, 196, true);
    } else if (pop == QStringLiteral("adjustments")) {
        popRect = calcPopRect(compact ? maxPopW : 280, qBound(280, int(H * 0.72), 480), false);
    } else if (pop == QStringLiteral("layers")) {
        popRect = calcPopRect(compact ? maxPopW : qBound(290, int(W * 0.30), 360), qBound(280, int(H * 0.68), maxPopH), true);
    } else if (pop == QStringLiteral("brushes")) {
        popRect = calcPopRect(compact ? maxPopW : qBound(380, int(W * 0.42), 480), qBound(300, int(H * 0.70), maxPopH), true);
    } else if (pop == QStringLiteral("color")) {
        popRect = calcPopRect(compact ? maxPopW : 340, 456, true);
    } else if (pop == QStringLiteral("radial")) {
        const int radialSz = qMin(264, qMin(W, H) - margin * 4);
        popRect = QRect((W - radialSz) / 2, (H - radialSz) / 2, radialSz, radialSz);
    } else if (pop == QStringLiteral("history")) {
        const int histW = qMin(compact ? maxPopW : 290, W - margin * 2);
        const int histH = qMin(340, qMax(180, H - margin - bottomSafeMargin - pillH - 16));
        const int histX = qBound(margin, sideX, qMax(margin, W - histW - margin));
        const int histY = (sideY - histH - 8 >= margin)
                              ? (sideY - histH - 8)
                              : qMin(H - histH - bottomSafeMargin, sideY + pillH + 8);
        popRect = QRect(histX, histY, histW, histH);
    }
    m_popoverHost->setGeometry(popRect);

    const int animW = qMax(240, W - margin * 2);
    m_animationBar->setGeometry(margin, H - animH - bottomSafeMargin, animW, animH);

    const int ctxH = compact ? 46 : 54;
    const int ctxW = qMin(maxPopW, 780);
    const int ctxBottom = compact
                              ? (bottomStackY - ctxH - 6)
                              : (m_controller->animationAssistVisible() ? (H - animH - bottomSafeMargin - margin - ctxH) : (H - ctxH - bottomSafeMargin));
    m_contextToolBar->setGeometry(popLeftMin + (maxPopW - ctxW) / 2, qMax(margin, ctxBottom), ctxW, ctxH);

    const int pillSize = compact ? 42 : 46;
    m_restorePill->setGeometry(W - pillSize - margin, margin, pillSize, pillSize);

    // ONLY exclude vertical left/right side dock from Android back-edge gesture;
    // NEVER exclude the bottom bar so Android's bottom recent-apps swipe stays 100% free!
    if (m_controller->touchStudioEnabled() && m_controller->hudVisible() && (dockLeft || dockRight)) {
        updateAndroidEdgeExclusion(dockRect);
    } else {
        updateAndroidEdgeExclusion(QRect());
    }

    // Force OpenGL canvas repaint behind moved overlays so zero ghost lines remain!
    repaintCanvasBehindOverlay();
}

void TouchStudioOverlay::updateAndroidEdgeExclusion(const QRect &sidebarRect)
{
#ifdef Q_OS_ANDROID
    const qreal dpr = (m_mainWindow && m_mainWindow->windowHandle())
                          ? m_mainWindow->windowHandle()->devicePixelRatio()
                          : 1.0;
    if (sidebarRect.isEmpty()) {
        QJniObject::callStaticMethod<void>(
            "org/krita/android/MainActivity",
            "setEdgeExclusionRect",
            "(IIII)V",
            0, 0, 0, 0);
    } else {
        const int x = qMax(0, int((sidebarRect.x() - 12) * dpr));
        const int y = qMax(0, int(sidebarRect.y() * dpr));
        const int w = int((sidebarRect.width() + 24) * dpr);
        const int h = int(sidebarRect.height() * dpr);
        QJniObject::callStaticMethod<void>(
            "org/krita/android/MainActivity",
            "setEdgeExclusionRect",
            "(IIII)V",
            x, y, w, h);
    }
#else
    Q_UNUSED(sidebarRect);
#endif
}
