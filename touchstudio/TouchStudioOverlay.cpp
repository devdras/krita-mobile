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
#include <QQmlContext>
#include <QQmlEngine>
#include <QScopedValueRollback>
#include <QScreen>
#include <QStatusBar>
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
        connect(m_controller, &TouchStudioController::activePopoverChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::activeToolChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::animationAssistVisibleChanged,
                this, &TouchStudioOverlay::applyState);
        connect(m_controller, &TouchStudioController::toolOptionsVisibleChanged,
                this, &TouchStudioOverlay::applyState);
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
        w->setAttribute(Qt::WA_TranslucentBackground, true);
        w->setAttribute(Qt::WA_AlwaysStackOnTop, true);
        w->setClearColor(Qt::transparent);
    } else {
        w->setClearColor(QColor(QStringLiteral("#111116")));
    }
    w->setFocusPolicy((opaque || allowFocus) ? Qt::StrongFocus : Qt::NoFocus);
    w->engine()->addImageProvider(QStringLiteral("touchstudio"),
                                  new TouchStudioImageProvider(m_controller));
    w->rootContext()->setContextProperty(QStringLiteral("touchStudio"), m_controller);
    w->setSource(qmlUrl);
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
    m_wrenchPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/WrenchPopover.qml")), false, true);
    m_toolsPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/ToolsPopover.qml")), false, false);
    m_sizePopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/BrushSizePopover.qml")), false, false);
    m_opacityPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/BrushOpacityPopover.qml")), false, false);
    m_adjustmentsPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/AdjustmentsPopover.qml")), false, false);
    m_layersPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/LayersPopover.qml")), false, true);
    m_brushPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/BrushPopover.qml")), false, true);
    m_colorPopover = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/ColorPopover.qml")), false, false);
    m_contextToolBar = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/ContextToolBar.qml")), false, false);
    m_animationBar = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/AnimationBar.qml")), false, false);
    m_radialMenu = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/RadialMenu.qml")), false, false);
    m_restorePill = createOverlayWidget(QUrl(QStringLiteral("qrc:/touchstudio/qml/RestorePill.qml")), false, false);
}

QWidget *TouchStudioOverlay::activePopoverWidget() const
{
    if (!m_controller) {
        return nullptr;
    }
    const QString pop = m_controller->activePopover();
    if (pop == QStringLiteral("wrench")) return m_wrenchPopover;
    if (pop == QStringLiteral("tools")) return m_toolsPopover;
    if (pop == QStringLiteral("size")) return m_sizePopover;
    if (pop == QStringLiteral("opacity")) return m_opacityPopover;
    if (pop == QStringLiteral("adjustments")) return m_adjustmentsPopover;
    if (pop == QStringLiteral("layers")) return m_layersPopover;
    if (pop == QStringLiteral("brushes")) return m_brushPopover;
    if (pop == QStringLiteral("color")) return m_colorPopover;
    if (pop == QStringLiteral("radial")) return m_radialMenu;
    return nullptr;
}

bool TouchStudioOverlay::eventFilter(QObject *watched, QEvent *event)
{
    if (watched == m_mainWindow) {
        if (event->type() == QEvent::Resize || event->type() == QEvent::Show) {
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
        m_toolsPopover->hide();
        m_sizePopover->hide();
        m_opacityPopover->hide();
        m_adjustmentsPopover->hide();
        m_layersPopover->hide();
        m_brushPopover->hide();
        m_colorPopover->hide();
        m_contextToolBar->hide();
        m_animationBar->hide();
        m_radialMenu->hide();
        m_restorePill->hide();
        updateAndroidEdgeExclusion(QRect());

        if (m_chromeHidden) {
            restoreDesktopChrome();
        }

        m_modeSwitchPill->show();
        m_modeSwitchPill->raise();

        const bool menuOpen = (m_controller->activePopover() == QStringLiteral("wrench"));
        m_wrenchPopover->setVisible(menuOpen);
        if (menuOpen) {
            m_wrenchPopover->raise();
        }
        updateGeometry();
        return;
    }

    // Case 2: Tablet Mode — First Screen (Gallery Home, no open canvas)
    // Hide desktop chrome behind GalleryHome too so starting a new canvas NEVER flashes old UI!
    if (!hasCanvas) {
        enforceDesktopChromeHidden();
        m_modeSwitchPill->hide();
        m_topBar->hide();
        m_sideBar->hide();
        m_toolsPopover->hide();
        m_sizePopover->hide();
        m_opacityPopover->hide();
        m_adjustmentsPopover->hide();
        m_layersPopover->hide();
        m_brushPopover->hide();
        m_colorPopover->hide();
        m_contextToolBar->hide();
        m_animationBar->hide();
        m_radialMenu->hide();
        m_restorePill->hide();
        updateAndroidEdgeExclusion(QRect());

        m_controller->refreshRecentDocuments();
        m_controller->refreshRecoverableAutosaves();

        m_galleryHome->show();
        m_galleryHome->raise();

        const bool menuOpen = (m_controller->activePopover() == QStringLiteral("wrench"));
        m_wrenchPopover->setVisible(menuOpen);
        if (menuOpen) {
            m_wrenchPopover->raise();
        }
        updateGeometry();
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

    m_topBar->setVisible(hud);
    m_sideBar->setVisible(hud);
    m_wrenchPopover->setVisible(hud && pop == QStringLiteral("wrench"));
    m_toolsPopover->setVisible(hud && pop == QStringLiteral("tools"));
    m_sizePopover->setVisible(hud && pop == QStringLiteral("size"));
    m_opacityPopover->setVisible(hud && pop == QStringLiteral("opacity"));
    m_adjustmentsPopover->setVisible(hud && pop == QStringLiteral("adjustments"));
    m_layersPopover->setVisible(hud && pop == QStringLiteral("layers"));
    m_brushPopover->setVisible(hud && pop == QStringLiteral("brushes"));
    m_colorPopover->setVisible(hud && pop == QStringLiteral("color"));
    m_contextToolBar->setVisible(showContextBar);
    m_animationBar->setVisible(showAnimBar);
    m_radialMenu->setVisible(hud && pop == QStringLiteral("radial"));
    m_restorePill->setVisible(!hud);

    if (hud) {
        m_topBar->raise();
        m_sideBar->raise();
        if (m_contextToolBar->isVisible()) m_contextToolBar->raise();
        if (m_animationBar->isVisible()) m_animationBar->raise();
        if (m_radialMenu->isVisible()) m_radialMenu->raise();
        if (m_wrenchPopover->isVisible()) m_wrenchPopover->raise();
        if (m_toolsPopover->isVisible()) m_toolsPopover->raise();
        if (m_sizePopover->isVisible()) m_sizePopover->raise();
        if (m_opacityPopover->isVisible()) m_opacityPopover->raise();
        if (m_adjustmentsPopover->isVisible()) m_adjustmentsPopover->raise();
        if (m_layersPopover->isVisible()) m_layersPopover->raise();
        if (m_brushPopover->isVisible()) m_brushPopover->raise();
        if (m_colorPopover->isVisible()) m_colorPopover->raise();
    } else {
        m_restorePill->raise();
    }

    updateGeometry();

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
    const int margin = compact ? 8 : 12;
    // In Desktop Mode, sit cleanly inside the empty top-right of QMenuBar (zero toolbar overlap)
    m_modeSwitchPill->setGeometry(qMax(margin, W - 96 - margin), 2, 96, 28);

    const int topBarH = compact ? 48 : 54;
    const int topBarW = qMax(240, W - margin * 2);
    const int topBarY = qBound(margin, margin + m_controller->topBarOffsetY(), qMax(margin, H - topBarH - margin));
    m_topBar->setGeometry(margin, topBarY, topBarW, topBarH);

    // Compact floating Bottom-Left Undo / Redo / Radial pill (draggable anywhere!)
    const int pillW = 158;
    const int pillH = compact ? 42 : 44;
    const int animH = compact ? 52 : 58;
    const int basePillY = m_controller->animationAssistVisible()
                              ? (H - animH - margin * 2 - pillH)
                              : (H - pillH - margin);
    const int basePillX = m_controller->leftHanded() ? (W - pillW - margin) : margin;
    const int sideX = qBound(margin, basePillX + m_controller->sideBarOffsetX(), qMax(margin, W - pillW - margin));
    const int sideY = qBound(margin, basePillY + m_controller->sideBarOffsetY(), qMax(margin, H - pillH - margin));
    const QRect sideRect(sideX, sideY, pillW, pillH);
    m_sideBar->setGeometry(sideRect);

    const int radialSz = qMin(264, qMin(W, H) - margin * 4);
    m_radialMenu->setGeometry((W - radialSz) / 2, (H - radialSz) / 2, radialSz, radialSz);

    const int popTop = topBarY + topBarH + 6;
    const int maxPopW = qMax(220, W - margin * 2);
    const int maxPopH = qMax(180, H - popTop - margin * 2);

    const int wrenchW = qMin(compact ? maxPopW : 310, maxPopW);
    const int wrenchH = qMin(qBound(280, int(H * 0.72), 480), maxPopH);
    const int wrenchX = compact ? margin : (m_controller->touchStudioEnabled() ? margin : qMax(margin, W - wrenchW - margin));
    m_wrenchPopover->setGeometry(wrenchX, popTop, wrenchW, wrenchH);

    const int toolsW = qMin(compact ? maxPopW : 340, maxPopW);
    const int toolsH = qMin(qBound(300, int(H * 0.76), 540), maxPopH);
    const int toolsX = compact ? margin : qBound(margin, margin + 96, qMax(margin, W - toolsW - margin));
    m_toolsPopover->setGeometry(toolsX, popTop, toolsW, toolsH);

    const int sizeW = qMin(310, maxPopW);
    const int sizeH = qMin(132, maxPopH);
    const int sizeX = compact ? (W - sizeW) / 2 : qBound(margin, W - sizeW - 150, qMax(margin, W - sizeW - margin));
    m_sizePopover->setGeometry(sizeX, popTop, sizeW, sizeH);

    const int opW = qMin(310, maxPopW);
    const int opH = qMin(196, maxPopH);
    const int opX = compact ? (W - opW) / 2 : qBound(margin, W - opW - 90, qMax(margin, W - opW - margin));
    m_opacityPopover->setGeometry(opX, popTop, opW, opH);

    const int adjW = qMin(compact ? maxPopW : 280, maxPopW);
    const int adjH = qMin(qBound(280, int(H * 0.72), 480), maxPopH);
    const int adjX = compact ? margin : qBound(margin, margin + 96, qMax(margin, W - adjW - margin));
    m_adjustmentsPopover->setGeometry(adjX, popTop, adjW, adjH);

    const int layersW = qMin(compact ? maxPopW : qBound(290, int(W * 0.30), 360), maxPopW);
    const int layersH = qMin(qBound(280, int(H * 0.68), maxPopH), maxPopH);
    m_layersPopover->setGeometry(W - layersW - margin, popTop, layersW, layersH);

    const int brushW = qMin(compact ? maxPopW : qBound(380, int(W * 0.42), 480), maxPopW);
    const int brushH = qMin(qBound(300, int(H * 0.70), maxPopH), maxPopH);
    m_brushPopover->setGeometry(W - brushW - margin, popTop, brushW, brushH);

    const int colorW = qMin(compact ? maxPopW : 340, maxPopW);
    const int colorH = qMin(456, maxPopH);
    m_colorPopover->setGeometry(W - colorW - margin, popTop, colorW, colorH);

    const int animW = qMax(240, W - margin * 2);
    m_animationBar->setGeometry(margin, H - animH - margin, animW, animH);

    const int ctxH = compact ? 46 : 54;
    const int ctxW = qMin(W - margin * 2, 780);
    // On narrow phones, stack ContextToolBar above BottomUndoPill so they never overlap!
    const int ctxBottom = compact
                              ? (basePillY - ctxH - 6)
                              : (m_controller->animationAssistVisible() ? (H - animH - margin * 2 - ctxH) : (H - ctxH - margin));
    m_contextToolBar->setGeometry((W - ctxW) / 2, qMax(popTop, ctxBottom), ctxW, ctxH);

    const int pillSize = compact ? 42 : 46;
    m_restorePill->setGeometry(W - pillSize - margin, margin, pillSize, pillSize);

    if (m_controller->touchStudioEnabled() && m_controller->hudVisible() && m_sideBar->isVisible()) {
        updateAndroidEdgeExclusion(sideRect);
    } else {
        updateAndroidEdgeExclusion(QRect());
    }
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
