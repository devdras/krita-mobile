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
#include <QMdiArea>
#include <QMdiSubWindow>
#include <QMenuBar>
#include <QPainter>
#include <QPainterPath>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QRegion>
#include <QScopedValueRollback>
#include <QScreen>
#include <QStatusBar>
#include <QSurfaceFormat>
#include <QTabBar>
#include <QTimer>
#include <QToolBar>
#include <QUrl>
#include <QWindow>

#ifdef Q_OS_ANDROID
#if QT_VERSION >= QT_VERSION_CHECK(6, 0, 0)
#include <QJniObject>
#else
#include <QAndroidJniObject>
using QJniObject = QAndroidJniObject;
#endif
#endif

#include <KisMainWindow.h>
#include <KisQQuickWidget.h>
#include <KisViewManager.h>
#include <kis_action.h>
#include <kis_action_manager.h>
#include <kis_canvas2.h>

namespace {
void applyRoundedMask(QWidget *w, int radius)
{
    if (!w || w->width() <= 0 || w->height() <= 0) {
        return;
    }
    if (radius <= 0) {
        w->clearMask();
        return;
    }
    QPainterPath path;
    const int r = qMin(radius, qMin(w->width(), w->height()) / 2);
    path.addRoundedRect(QRectF(0, 0, w->width(), w->height()), r, r);
    w->setMask(QRegion(path.toFillPolygon().toPolygon()));
}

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

    // Re-apply HUD geometry & Android edge-exclusion cleanly after resume from background
    if (auto *app = qobject_cast<QApplication *>(QCoreApplication::instance())) {
        app->installEventFilter(this);
        connect(app, &QGuiApplication::applicationStateChanged,
                this, [this](Qt::ApplicationState state) {
                    if (state == Qt::ApplicationActive) {
                        QTimer::singleShot(120, this, &TouchStudioOverlay::applyState);
                    }
                });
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
    // Capture initial desktop chrome visibility BEFORE the very first hide so Desktop Mode restores cleanly
    if (!m_chromeHidden) {
        if (QMenuBar *mb = m_mainWindow->menuBar()) {
            m_savedMenuBarVisible = mb->isVisible();
        }
        if (QStatusBar *sb = m_mainWindow->statusBar()) {
            m_savedStatusBarVisible = sb->isVisible();
        }
        m_savedToolBars.clear();
        const auto toolBars = m_mainWindow->findChildren<QToolBar *>();
        for (QToolBar *tb : toolBars) {
            m_savedToolBars.append({tb, tb->isVisible()});
        }
        m_savedDocks.clear();
        const auto docks = m_mainWindow->dockWidgets();
        for (QDockWidget *dock : docks) {
            m_savedDocks.append({dock, dock->isVisible()});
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
            dock->show();
        } else {
            dock->hide();
        }
    }
    // Hide QMdiArea tab bar & subwindow title bar so canvas is 100% edge-to-edge
    if (QMdiArea *mdi = m_mainWindow->findChild<QMdiArea *>()) {
        if (mdi->viewMode() != QMdiArea::TabbedView) {
            mdi->setViewMode(QMdiArea::TabbedView);
        }
        const auto tabBars = mdi->findChildren<QTabBar *>();
        for (QTabBar *tb : tabBars) {
            tb->hide();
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
            m_savedMenuBarVisible = mb->isVisible();
        }
        if (QStatusBar *sb = m_mainWindow->statusBar()) {
            m_savedStatusBarVisible = sb->isVisible();
        }

        m_savedToolBars.clear();
        const auto toolBars = m_mainWindow->findChildren<QToolBar *>();
        for (QToolBar *tb : toolBars) {
            m_savedToolBars.append({tb, tb->isVisible()});
        }

        m_savedDocks.clear();
        const auto docks = m_mainWindow->dockWidgets();
        for (QDockWidget *dock : docks) {
            m_savedDocks.append({dock, dock->isVisible()});
        }
        m_chromeHidden = true;
    }

    setKritaCanvasOnly(true);
    enforceDesktopChromeHidden();
    reapplyAndroidFullScreen();
}

void TouchStudioOverlay::restoreDesktopChrome()
{
    if (!m_mainWindow || !m_chromeHidden) {
        return;
    }

    setKritaCanvasOnly(false);

    if (QMenuBar *mb = m_mainWindow->menuBar()) {
        mb->setVisible(m_savedMenuBarVisible);
    }
    if (QStatusBar *sb = m_mainWindow->statusBar()) {
        sb->setVisible(m_savedStatusBarVisible);
    }
    for (const auto &entry : qAsConst(m_savedToolBars)) {
        if (entry.first) {
            entry.first->setVisible(entry.second);
        }
    }
    for (const auto &entry : qAsConst(m_savedDocks)) {
        if (entry.first) {
            entry.first->setVisible(entry.second);
        }
    }
    if (QMdiArea *mdi = m_mainWindow->findChild<QMdiArea *>()) {
        const auto tabBars = mdi->findChildren<QTabBar *>();
        for (QTabBar *tb : tabBars) {
            tb->show();
        }
    }

    m_chromeHidden = false;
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
    applyRoundedMask(m_modeSwitchPill, 14);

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
    applyRoundedMask(m_topBar, (!dockVertical && ultraCompact) ? 12 : 15);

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
            applyRoundedMask(m_snapPreview, 15);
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
    applyRoundedMask(m_sideBar, 14);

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
    int popRadius = 18;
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
        popRadius = radialSz / 2;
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
    applyRoundedMask(m_popoverHost, popRadius);

    const int animW = qMax(240, W - margin * 2);
    m_animationBar->setGeometry(margin, H - animH - bottomSafeMargin, animW, animH);
    applyRoundedMask(m_animationBar, 15);

    const int ctxH = compact ? 46 : 54;
    const int ctxW = qMin(maxPopW, 780);
    const int ctxBottom = compact
                              ? (bottomStackY - ctxH - 6)
                              : (m_controller->animationAssistVisible() ? (H - animH - bottomSafeMargin - margin - ctxH) : (H - ctxH - bottomSafeMargin));
    m_contextToolBar->setGeometry(popLeftMin + (maxPopW - ctxW) / 2, qMax(margin, ctxBottom), ctxW, ctxH);
    applyRoundedMask(m_contextToolBar, 14);

    const int pillSize = compact ? 42 : 46;
    m_restorePill->setGeometry(W - pillSize - margin, margin, pillSize, pillSize);
    applyRoundedMask(m_restorePill, pillSize / 2);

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
