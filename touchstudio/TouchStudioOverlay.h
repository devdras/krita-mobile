/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#ifndef TOUCHSTUDIOOVERLAY_H
#define TOUCHSTUDIOOVERLAY_H

#include <QObject>
#include <QPair>
#include <QPointer>
#include <QRect>
#include <QVector>

class QDockWidget;
class QToolBar;
class KisMainWindow;
class KisViewManager;
class KisQQuickWidget;
class TouchStudioController;

class TouchStudioOverlay : public QObject
{
    Q_OBJECT
public:
    explicit TouchStudioOverlay(KisViewManager *viewManager,
                                TouchStudioController *controller,
                                QObject *parent = nullptr);
    ~TouchStudioOverlay() override;

    bool eventFilter(QObject *watched, QEvent *event) override;

public Q_SLOTS:
    void applyState();
    void updateGeometry();

private:
    KisQQuickWidget *createOverlayWidget(const QUrl &qmlUrl, bool opaque = false, bool allowFocus = false);
    void ensureWidgetsCreated();
    void setKritaCanvasOnly(bool on);
    void reapplyAndroidFullScreen();
    void updateAndroidNativePinch(bool enabled);
    void refreshOverlaysAfterResume();
    void enforceDesktopChromeHidden();
    void hideDesktopChrome();
    void restoreDesktopChrome();
    void updateAndroidEdgeExclusion(const QRect &sidebarRect);
    void repaintCanvasBehindOverlay();
    QWidget *activePopoverWidget() const;

    QPointer<KisViewManager> m_viewManager;
    QPointer<KisMainWindow> m_mainWindow;
    QPointer<TouchStudioController> m_controller;

    QPointer<KisQQuickWidget> m_galleryHome;
    QPointer<KisQQuickWidget> m_modeSwitchPill;
    QPointer<KisQQuickWidget> m_topBar;
    QPointer<KisQQuickWidget> m_sideBar;
    QPointer<KisQQuickWidget> m_popoverHost;
    QPointer<KisQQuickWidget> m_contextToolBar;
    QPointer<KisQQuickWidget> m_animationBar;
    QPointer<KisQQuickWidget> m_restorePill;
    QPointer<QWidget> m_snapPreview;

    bool m_inApplyState{false};
    bool m_chromeHidden{false};
    bool m_savedMenuBarVisible{true};
    bool m_savedStatusBarVisible{true};
    QVector<QPair<QPointer<QToolBar>, bool>> m_savedToolBars;
    QVector<QPair<QPointer<QDockWidget>, bool>> m_savedDocks;
};

#endif // TOUCHSTUDIOOVERLAY_H
