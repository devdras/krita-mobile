/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "TouchStudioController.h"

#include <cmath>
#include <functional>
#include <QAction>
#include <QCoreApplication>
#include <QDateTime>
#include <QKeyEvent>
#include <QWidget>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImage>
#include <QStandardPaths>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QScreen>
#include <QTimer>
#include <QUrl>
#include <QVariantMap>
#include <KConfigGroup>
#include <KSharedConfig>
#include <kactioncollection.h>

#include <KoCanvasController.h>
#include <KoCanvasResourceProvider.h>
#include <KoColorModelStandardIds.h>
#include <KoColorSpaceRegistry.h>
#include <KoStore.h>
#include <KoToolBase.h>
#include <KoToolManager.h>

#include <KisDocument.h>
#include <kis_canvas2.h>
#include <kis_tool_proxy.h>
#include <KisMainWindow.h>
#include <KisPart.h>
#include <KisResourceModel.h>
#include <KisResourceTypes.h>
#include <KisTag.h>
#include <KisTagFilterResourceProxyModel.h>
#include <KisTagModel.h>
#include <KisViewManager.h>

#include <kis_action.h>
#include <kis_action_manager.h>
#include <kis_canvas_resource_provider.h>
#include <kis_config.h>
#include <kis_filter_strategy.h>
#include <kis_group_layer.h>
#include <kis_image.h>
#include <kis_image_animation_interface.h>
#include <kis_keyframe_channel.h>
#include <kis_layer.h>
#include <kis_layer_manager.h>
#include <kis_mask.h>
#include <kis_node.h>
#include <kis_node_manager.h>
#include <kis_paint_layer.h>
#include <kis_paintop_preset.h>
#include <kundo2stack.h>

namespace {
constexpr qreal kMinBrushPx = 1.0;
constexpr qreal kMaxBrushPx = 1000.0;
}

TouchStudioController::TouchStudioController(KisViewManager *viewManager, QObject *parent)
    : QObject(parent)
    , m_viewManager(viewManager)
{
    loadConfig();

    m_recentColorDebounce = new QTimer(this);
    m_recentColorDebounce->setSingleShot(true);
    m_recentColorDebounce->setInterval(250);
    connect(m_recentColorDebounce, &QTimer::timeout, this, [this]() {
        if (m_pendingRecentColor.isValid()) {
            pushRecentColor(m_pendingRecentColor);
        }
    });

    // Starter recent colors
    const QList<QColor> defaults = {
        QColor("#141418"), QColor("#FFFFFF"), QColor("#8A8A96"), QColor("#E53935"),
        QColor("#FB8C00"), QColor("#FDD835"), QColor("#43A047"), QColor("#1E88E5"),
        QColor("#8E24AA"), QColor("#D81B60"), QColor("#00ACC1"), QColor("#6D4C41")
    };
    for (const QColor &c : defaults) {
        m_recentColors.append(c);
    }

    if (auto *rp = resourceProvider()) {
        connect(rp, &KisCanvasResourceProvider::sigFGColorChanged,
                this, &TouchStudioController::slotFGColorChanged);
        connect(rp, &KisCanvasResourceProvider::sigOpacityChanged,
                this, &TouchStudioController::slotOpacityChanged);
        connect(rp, &KisCanvasResourceProvider::sigNodeChanged,
                this, [this](const KisNodeSP) {
                    refreshLayers();
                    reconnectAnimationSignals();
                    Q_EMIT animationStateChanged();
                });
        connect(rp, &KisCanvasResourceProvider::sigPaintOpPresetChanged,
                this, [this](const KisPaintOpPresetSP preset) {
                    m_currentPresetName = preset ? preset->name() : QString();
                    if (preset) {
                        if (m_activeTool == QStringLiteral("smudge")) {
                            m_lastSmudgePreset = preset;
                        } else if (m_activeTool == QStringLiteral("eraser")) {
                            m_lastEraserPreset = preset;
                        } else {
                            m_lastBrushPreset = preset;
                        }
                    }
                    Q_EMIT currentPresetNameChanged();
                    Q_EMIT brushSizeChanged();
                    Q_EMIT brushOpacityChanged();
                    Q_EMIT brushFlowChanged();
                });
        if (auto *koRp = rp->resourceManager()) {
            connect(koRp, &KoCanvasResourceProvider::canvasResourceChanged,
                    this, &TouchStudioController::slotResourceChanged);
        }
    }

    connect(KoToolManager::instance(), &KoToolManager::changedTool,
            this, &TouchStudioController::slotActiveToolChanged);

    m_tagModel = new KisTagModel(ResourceType::PaintOpPresets, this);
    m_presetModel = new KisTagFilterResourceProxyModel(ResourceType::PaintOpPresets, this);

    if (m_touchStudioEnabled) {
        applyTabletInputDefaults();
    }

    refreshRecentDocuments();
    refreshBrushTags();
    refreshBrushPresets();
    syncFromResourceProvider();
}

KisCanvasResourceProvider *TouchStudioController::resourceProvider() const
{
    return m_viewManager ? m_viewManager->canvasResourceProvider() : nullptr;
}

void TouchStudioController::loadConfig()
{
    KConfigGroup cfg = KSharedConfig::openConfig()->group(QStringLiteral("TouchStudio"));
#ifdef Q_OS_ANDROID
    const bool defaultEnabled = true;
#else
    const bool defaultEnabled = false;
#endif
    m_touchStudioEnabled = cfg.readEntry(QStringLiteral("Enabled"), defaultEnabled);
    m_leftHanded = cfg.readEntry(QStringLiteral("LeftHanded"), false);
    m_sideBarOffsetX = cfg.readEntry(QStringLiteral("SideBarOffsetX"), 0);
    m_sideBarOffsetY = cfg.readEntry(QStringLiteral("SideBarOffsetY"), 0);
    m_topBarOffsetX = cfg.readEntry(QStringLiteral("TopBarOffsetX"), 0);
    m_topBarOffsetY = cfg.readEntry(QStringLiteral("TopBarOffsetY"), 0);
    m_floatVertical = cfg.readEntry(QStringLiteral("FloatVertical"), false);
    m_dockEdge = cfg.readEntry(QStringLiteral("DockEdge"), QStringLiteral("top"));
    if (m_dockEdge != QStringLiteral("top")
        && m_dockEdge != QStringLiteral("bottom")
        && m_dockEdge != QStringLiteral("left")
        && m_dockEdge != QStringLiteral("right")
        && m_dockEdge != QStringLiteral("float")) {
        m_dockEdge = QStringLiteral("top");
    }
    m_favoriteBrushes = cfg.readEntry(QStringLiteral("FavoriteBrushes"), QStringList());

    // Load custom palettes (JSON array of { name, colors: ["#RRGGBB", ...] })
    m_customPalettes.clear();
    const QString palJson = cfg.readEntry(QStringLiteral("CustomPalettes"), QString());
    if (!palJson.isEmpty()) {
        const QJsonDocument doc = QJsonDocument::fromJson(palJson.toUtf8());
        if (doc.isArray()) {
            const QJsonArray arr = doc.array();
            for (const QJsonValue &val : arr) {
                const QJsonObject obj = val.toObject();
                QVariantMap pal;
                pal.insert(QStringLiteral("name"), obj.value(QStringLiteral("name")).toString());
                QVariantList cols;
                const QJsonArray cArr = obj.value(QStringLiteral("colors")).toArray();
                for (const QJsonValue &cv : cArr) {
                    cols.append(cv.toString());
                }
                pal.insert(QStringLiteral("colors"), cols);
                m_customPalettes.append(pal);
            }
        }
    }
    if (m_customPalettes.isEmpty()) {
        QVariantMap starter;
        starter.insert(QStringLiteral("name"), QStringLiteral("My Palette"));
        starter.insert(QStringLiteral("colors"), QVariantList{
            QStringLiteral("#141418"), QStringLiteral("#FFFFFF"),
            QStringLiteral("#E53935"), QStringLiteral("#FB8C00"),
            QStringLiteral("#FDD835"), QStringLiteral("#43A047"),
            QStringLiteral("#1E88E5"), QStringLiteral("#8E24AA")
        });
        m_customPalettes.append(starter);
    }
    m_activePaletteIndex = qBound(0, cfg.readEntry(QStringLiteral("ActivePaletteIndex"), 0), m_customPalettes.size() - 1);

    KisConfig kcfg(true);
    m_fingerPainting = !kcfg.disableTouchOnCanvas();
}

void TouchStudioController::saveConfig() const
{
    KConfigGroup cfg = KSharedConfig::openConfig()->group(QStringLiteral("TouchStudio"));
    cfg.writeEntry(QStringLiteral("Enabled"), m_touchStudioEnabled);
    cfg.writeEntry(QStringLiteral("LeftHanded"), m_leftHanded);
    cfg.writeEntry(QStringLiteral("SideBarOffsetX"), m_sideBarOffsetX);
    cfg.writeEntry(QStringLiteral("SideBarOffsetY"), m_sideBarOffsetY);
    cfg.writeEntry(QStringLiteral("TopBarOffsetX"), m_topBarOffsetX);
    cfg.writeEntry(QStringLiteral("TopBarOffsetY"), m_topBarOffsetY);
    cfg.writeEntry(QStringLiteral("FloatVertical"), m_floatVertical);
    cfg.writeEntry(QStringLiteral("DockEdge"), m_dockEdge);
    cfg.writeEntry(QStringLiteral("FavoriteBrushes"), m_favoriteBrushes);
    cfg.writeEntry(QStringLiteral("ActivePaletteIndex"), m_activePaletteIndex);

    QJsonArray arr;
    for (const QVariant &v : m_customPalettes) {
        const QVariantMap pal = v.toMap();
        QJsonObject obj;
        obj.insert(QStringLiteral("name"), pal.value(QStringLiteral("name")).toString());
        QJsonArray cArr;
        for (const QVariant &cv : pal.value(QStringLiteral("colors")).toList()) {
            cArr.append(cv.toString());
        }
        obj.insert(QStringLiteral("colors"), cArr);
        arr.append(obj);
    }
    cfg.writeEntry(QStringLiteral("CustomPalettes"), QString::fromUtf8(QJsonDocument(arr).toJson(QJsonDocument::Compact)));
    cfg.sync();
}

void TouchStudioController::applyTabletInputDefaults()
{
    KisConfig cfg(false);
#ifdef Q_OS_ANDROID
    cfg.writeEntry(QStringLiteral("disableTouchOnCanvas"), !m_fingerPainting);
#endif
    // Disable Krita's desktop floating Selection Action Bar in Touch Studio Mode
    // (replaced by Touch Studio's sleek bottom ContextToolBar)
    if (m_touchStudioEnabled) {
        cfg.setSelectionActionBar(false);
        if (QAction *act = findKritaAction(QStringLiteral("selection_action_bar"))) {
            if (act->isChecked()) {
                act->setChecked(false);
            }
        }
    }
}

void TouchStudioController::setFingerPainting(bool enabled)
{
    if (m_fingerPainting == enabled) {
        return;
    }
    m_fingerPainting = enabled;
    KisConfig cfg(false);
    cfg.writeEntry(QStringLiteral("disableTouchOnCanvas"), !m_fingerPainting);
    Q_EMIT fingerPaintingChanged(m_fingerPainting);
}

void TouchStudioController::reconnectAnimationSignals()
{
    disconnect(m_animTimeConn);
    disconnect(m_animAddConn);
    disconnect(m_animRemConn);

    if (!m_viewManager || !m_viewManager->image()) {
        return;
    }
    if (auto *anim = m_viewManager->image()->animationInterface()) {
        m_animTimeConn = connect(anim, &KisImageAnimationInterface::sigUiTimeChanged,
                                 this, [this](int) { Q_EMIT animationStateChanged(); });
    }
    if (KisNodeSP node = m_viewManager->activeNode()) {
        if (KisKeyframeChannel *ch = node->getKeyframeChannel(KisKeyframeChannel::Raster.id())) {
            m_animAddConn = connect(ch, &KisKeyframeChannel::sigAnyKeyframeChange,
                                    this, [this]() { Q_EMIT animationStateChanged(); });
        }
    }
}

KisPaintOpPresetSP TouchStudioController::findDefaultSmudgePreset() const
{
    if (!m_presetModel) {
        return nullptr;
    }
    const int count = m_presetModel->rowCount();
    const QStringList needles = { QStringLiteral("smudge"), QStringLiteral("blender"), QStringLiteral("blur") };
    for (const QString &needle : needles) {
        for (int i = 0; i < count; ++i) {
            const QString name = m_presetModel->index(i, KisAbstractResourceModel::Name)
                                     .data(Qt::DisplayRole).toString();
            if (name.contains(needle, Qt::CaseInsensitive)) {
                KoResourceSP res = m_presetModel->resourceForIndex(m_presetModel->index(i, 0));
                if (KisPaintOpPresetSP preset = res.dynamicCast<KisPaintOpPreset>()) {
                    return preset;
                }
            }
        }
    }
    return nullptr;
}

void TouchStudioController::setTouchStudioEnabled(bool enabled)
{
    if (m_touchStudioEnabled == enabled) {
        return;
    }
    m_touchStudioEnabled = enabled;
    closePopover();
    if (enabled) {
        applyTabletInputDefaults();
    }
    saveConfig();
    Q_EMIT touchStudioEnabledChanged(enabled);
}

void TouchStudioController::setHudVisible(bool visible)
{
    if (m_hudVisible == visible) {
        return;
    }
    m_hudVisible = visible;
    if (!visible) {
        closePopover();
    }
    Q_EMIT hudVisibleChanged(visible);
}

void TouchStudioController::setLeftHanded(bool left)
{
    if (m_leftHanded == left) {
        return;
    }
    m_leftHanded = left;
    saveConfig();
    Q_EMIT leftHandedChanged(left);
}

void TouchStudioController::setAnimationAssistVisible(bool visible)
{
    if (m_animationAssistVisible == visible) {
        return;
    }
    m_animationAssistVisible = visible;
    if (visible) {
        refreshAnimationState();
    }
    Q_EMIT animationAssistVisibleChanged(visible);
}

int TouchStudioController::animCurrentFrame() const
{
    if (m_viewManager && m_viewManager->image() && m_viewManager->image()->animationInterface()) {
        return m_viewManager->image()->animationInterface()->currentTime();
    }
    return 0;
}

int TouchStudioController::animFps() const
{
    if (m_viewManager && m_viewManager->image() && m_viewManager->image()->animationInterface()) {
        return qMax(1, m_viewManager->image()->animationInterface()->framerate());
    }
    return 24;
}

void TouchStudioController::setAnimFps(int fps)
{
    if (m_viewManager && m_viewManager->image() && m_viewManager->image()->animationInterface()) {
        m_viewManager->image()->animationInterface()->setFramerate(qBound(1, fps, 60));
        Q_EMIT animationStateChanged();
    }
}

bool TouchStudioController::animOnionSkin() const
{
    if (m_viewManager && m_viewManager->actionManager()) {
        if (QAction *act = m_viewManager->actionManager()->actionByName(QStringLiteral("toggle_onion_skin"))) {
            return act->isChecked();
        }
    }
    return false;
}

void TouchStudioController::setActivePopover(const QString &popover)
{
    if (m_activePopover == popover) {
        return;
    }
    m_activePopover = popover;
    if (popover == QStringLiteral("layers")) {
        refreshLayers();
    } else if (popover == QStringLiteral("brushes")) {
        refreshBrushTags();
        refreshBrushPresets();
    }
    Q_EMIT activePopoverChanged(m_activePopover);
}

void TouchStudioController::togglePopover(const QString &popover)
{
    setActivePopover(m_activePopover == popover ? QString() : popover);
}

void TouchStudioController::setWrenchOpen(bool open)
{
    setActivePopover(open ? QStringLiteral("wrench") : QString());
}

void TouchStudioController::closePopover()
{
    if (m_activePopover == QStringLiteral("color")) {
        commitRecentColor();
    }
    setActivePopover(QString());
}

qreal TouchStudioController::brushSize() const
{
    if (auto *rp = resourceProvider()) {
        return qBound(kMinBrushPx, rp->size(), kMaxBrushPx);
    }
    return 20.0;
}

void TouchStudioController::setBrushSize(qreal px)
{
    if (auto *rp = resourceProvider()) {
        rp->setSize(qBound(kMinBrushPx, px, kMaxBrushPx));
        Q_EMIT brushSizeChanged();
    }
}

qreal TouchStudioController::brushSizeNorm() const
{
    return std::log(brushSize() / kMinBrushPx) / std::log(kMaxBrushPx / kMinBrushPx);
}

void TouchStudioController::setBrushSizeNorm(qreal norm)
{
    const qreal clamped = qBound(0.0, norm, 1.0);
    setBrushSize(kMinBrushPx * std::pow(kMaxBrushPx / kMinBrushPx, clamped));
}

qreal TouchStudioController::brushOpacity() const
{
    if (auto *rp = resourceProvider()) {
        return qBound(0.0, rp->opacity(), 1.0);
    }
    return 1.0;
}

void TouchStudioController::setBrushOpacity(qreal opacity)
{
    if (auto *rp = resourceProvider()) {
        rp->setOpacity(qBound(0.0, opacity, 1.0));
        Q_EMIT brushOpacityChanged();
    }
}

qreal TouchStudioController::brushFlow() const
{
    if (auto *rp = resourceProvider()) {
        return qBound(0.0, rp->flow(), 1.0);
    }
    return 1.0;
}

void TouchStudioController::setBrushFlow(qreal flow)
{
    if (auto *rp = resourceProvider()) {
        rp->setFlow(qBound(0.0, flow, 1.0));
        Q_EMIT brushFlowChanged();
    }
}

QColor TouchStudioController::foregroundColor() const
{
    if (auto *rp = resourceProvider()) {
        return rp->fgColor().toQColor();
    }
    return Qt::black;
}

void TouchStudioController::setForegroundColor(const QColor &color)
{
    if (!color.isValid()) {
        return;
    }
    if (auto *rp = resourceProvider()) {
        const KoColorSpace *cs = KoColorSpaceRegistry::instance()->rgb8();
        rp->setFGColor(KoColor(color, cs));
        Q_EMIT foregroundColorChanged();
    }
}

void TouchStudioController::commitRecentColor()
{
    pushRecentColor(foregroundColor());
}

void TouchStudioController::pushRecentColor(const QColor &color)
{
    if (!color.isValid()) {
        return;
    }
    const QColor opaque(color.red(), color.green(), color.blue());
    // Deduplicate exact and perceptually near-identical shades so dragging never fills all boxes
    for (int i = 0; i < m_recentColors.size(); ++i) {
        const QColor existing = m_recentColors[i].value<QColor>();
        const int diff = qAbs(existing.red() - opaque.red())
                         + qAbs(existing.green() - opaque.green())
                         + qAbs(existing.blue() - opaque.blue());
        if (diff < 24) {
            m_recentColors.removeAt(i);
            break;
        }
    }
    m_recentColors.prepend(opaque);
    while (m_recentColors.size() > 16) {
        m_recentColors.removeLast();
    }
    Q_EMIT recentColorsChanged();
}

bool TouchStudioController::eraserMode() const
{
    if (auto *rp = resourceProvider()) {
        return rp->eraserMode();
    }
    return false;
}

void TouchStudioController::ensurePaintLayerActive()
{
    if (!m_viewManager || !m_viewManager->image()) {
        return;
    }
    KisNodeSP active = m_viewManager->activeNode();
    // Already on a paintable layer or mask — nothing to do
    if (active && (dynamic_cast<KisPaintLayer *>(active.data())
                   || active->inherits("KisMask"))) {
        return;
    }
    // Find nearest existing paint layer (e.g. right below a Vector/Text layer or inside a Group)
    KisImageSP img = m_viewManager->image();
    KisNodeSP root = img->root();
    if (!root) {
        return;
    }
    KisNodeSP foundPaint;
    std::function<void(KisNodeSP)> findTopPaint = [&](KisNodeSP parent) {
        for (int i = parent->childCount() - 1; i >= 0 && !foundPaint; --i) {
            KisNodeSP child = parent->at(i);
            if (!child || child->isFakeNode()) {
                continue;
            }
            if (dynamic_cast<KisPaintLayer *>(child.data()) && child->visible() && !child->userLocked()) {
                foundPaint = child;
                return;
            }
            if (child->childCount() > 0) {
                findTopPaint(child);
            }
        }
    };
    findTopPaint(root);
    if (foundPaint && m_viewManager->nodeManager()) {
        m_viewManager->nodeManager()->slotUiActivatedNode(foundPaint);
        refreshLayers();
    } else {
        addPaintLayer();
    }
}

void TouchStudioController::sendCanvasKey(int qtKey)
{
    if (!m_viewManager || !m_viewManager->canvasBase()) {
        return;
    }
    if (QWidget *cw = m_viewManager->canvasBase()->canvasWidget()) {
        cw->setFocus();
        QKeyEvent press(QEvent::KeyPress, qtKey, Qt::NoModifier);
        QKeyEvent release(QEvent::KeyRelease, qtKey, Qt::NoModifier);
        QCoreApplication::sendEvent(cw, &press);
        QCoreApplication::sendEvent(cw, &release);
    }
}

void TouchStudioController::commitCanvasTool()
{
    // Use Krita's canonical KisToolInvocationAction commit path so Bezier Curve,
    // Polygon, Polyline, Crop, and Transform all commit cleanly without keyboard focus!
    if (m_viewManager && m_viewManager->image()) {
        m_viewManager->image()->requestStrokeEnd();
    }
    if (m_viewManager && m_viewManager->canvasBase()) {
        if (auto *tp = qobject_cast<KisToolProxy *>(m_viewManager->canvasBase()->toolProxy())) {
            tp->explicitUserStrokeEndRequest();
        }
    }
}

void TouchStudioController::cancelCanvasTool()
{
    if (m_viewManager && m_viewManager->image()) {
        m_viewManager->image()->requestStrokeCancellation();
    }
}

void TouchStudioController::undoCanvasPoint()
{
    if (m_viewManager && m_viewManager->canvasBase()) {
        if (KoToolBase *tool = KoToolManager::instance()->toolById(
                m_viewManager->canvasBase(), KoToolManager::instance()->activeToolId())) {
            tool->requestUndoDuringStroke();
        }
    }
}

void TouchStudioController::returnFromEyedropper()
{
    if (m_activeTool != QStringLiteral("eyedropper")) {
        return;
    }
    if (m_previousDrawTool == QStringLiteral("smudge")) {
        selectSmudge();
    } else if (m_previousDrawTool == QStringLiteral("eraser")) {
        selectEraser();
    } else if (m_previousDrawTool == QStringLiteral("fill")) {
        selectFillTool();
    } else {
        selectBrush();
    }
}

void TouchStudioController::selectBrush()
{
    if (m_activeTool == QStringLiteral("brush")) {
        toggleBrushPanel();
        return;
    }
    closePopover();
    ensurePaintLayerActive();
    if (auto *rp = resourceProvider()) {
        rp->setEraserMode(false);
        if (m_lastBrushPreset) {
            rp->setPaintOpPreset(m_lastBrushPreset);
        }
    }
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KritaShape/KisToolBrush"));
    m_activeTool = QStringLiteral("brush");
    m_previousDrawTool = m_activeTool;
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectSmudge()
{
    if (m_activeTool == QStringLiteral("smudge")) {
        toggleBrushPanel();
        return;
    }
    closePopover();
    ensurePaintLayerActive();
    if (auto *rp = resourceProvider()) {
        rp->setEraserMode(false);
        if (!m_lastSmudgePreset) {
            m_lastSmudgePreset = findDefaultSmudgePreset();
        }
        if (m_lastSmudgePreset) {
            rp->setPaintOpPreset(m_lastSmudgePreset);
        }
    }
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KritaShape/KisToolBrush"));
    m_activeTool = QStringLiteral("smudge");
    m_previousDrawTool = m_activeTool;
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectEraser()
{
    if (m_activeTool == QStringLiteral("eraser")) {
        toggleBrushPanel();
        return;
    }
    closePopover();
    ensurePaintLayerActive();
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KritaShape/KisToolBrush"));
    if (auto *rp = resourceProvider()) {
        rp->setEraserMode(true);
        if (m_lastEraserPreset) {
            rp->setPaintOpPreset(m_lastEraserPreset);
        }
    }
    m_activeTool = QStringLiteral("eraser");
    m_previousDrawTool = m_activeTool;
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectEyedropper()
{
    closePopover();
    if (m_activeTool != QStringLiteral("eyedropper")) {
        m_previousDrawTool = m_activeTool;
    }
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KritaSelected/KisToolColorSampler"));
    m_activeTool = QStringLiteral("eyedropper");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectFillTool()
{
    closePopover();
    ensurePaintLayerActive();
    if (auto *rp = resourceProvider()) {
        rp->setEraserMode(false);
    }
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KritaFill/KisToolFill"));
    m_activeTool = QStringLiteral("fill");
    m_previousDrawTool = m_activeTool;
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectSelectionTool()
{
    closePopover();
    if (m_activeSelectionToolId.isEmpty()) {
        m_activeSelectionToolId = QStringLiteral("KisToolSelectOutline");
    }
    KoToolManager::instance()->switchToolRequested(m_activeSelectionToolId);
    m_activeTool = QStringLiteral("selection");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectSelectionMode(const QString &toolId)
{
    if (toolId.isEmpty()) {
        return;
    }
    m_activeSelectionToolId = toolId;
    KoToolManager::instance()->switchToolRequested(toolId);
    m_activeTool = QStringLiteral("selection");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::setSelectionBooleanMode(const QString &mode)
{
    QString actionId;
    if (mode == QStringLiteral("replace")) {
        actionId = QStringLiteral("selection_tool_mode_replace");
    } else if (mode == QStringLiteral("add")) {
        actionId = QStringLiteral("selection_tool_mode_add");
    } else if (mode == QStringLiteral("subtract")) {
        actionId = QStringLiteral("selection_tool_mode_subtract");
    } else if (mode == QStringLiteral("intersect")) {
        actionId = QStringLiteral("selection_tool_mode_intersect");
    } else {
        return;
    }
    m_activeSelectionBooleanMode = mode;
    triggerKritaAction(actionId);
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectTransformTool()
{
    closePopover();
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KisToolTransform"));
    m_activeTransformMode = QStringLiteral("KisToolTransformFree");
    m_activeTool = QStringLiteral("transform");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectCropTool()
{
    closePopover();
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KisToolCrop"));
    m_activeTool = QStringLiteral("crop");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectReferenceTool()
{
    closePopover();
    KoToolManager::instance()->switchToolRequested(QStringLiteral("ToolReferenceImages"));
    m_activeTool = QStringLiteral("reference");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectTextTool()
{
    closePopover();
    KoToolManager::instance()->switchToolRequested(QStringLiteral("SvgTextTool"));
    m_activeNativeToolId = QStringLiteral("SvgTextTool");
    m_activeTool = QStringLiteral("text");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectNativeTool(const QString &toolId, const QString &touchToolKey)
{
    closePopover();
    // Always exit Eraser mode and ensure a paintable layer is active for raster Create/Edit tools!
    if (touchToolKey == QStringLiteral("shape")
        || touchToolKey == QStringLiteral("gradient")
        || touchToolKey == QStringLiteral("enclose_fill")
        || touchToolKey == QStringLiteral("smart_patch")) {
        ensurePaintLayerActive();
        if (auto *rp = resourceProvider()) {
            rp->setEraserMode(false);
        }
    }
    KoToolManager::instance()->switchToolRequested(toolId);
    m_activeNativeToolId = toolId;
    m_activeTool = touchToolKey;
    Q_EMIT activeToolChanged();
}

void TouchStudioController::triggerAction(const QString &actionName)
{
    closePopover();
    triggerKritaAction(actionName);
}

void TouchStudioController::triggerUndo() { triggerKritaAction(QStringLiteral("edit_undo")); }
void TouchStudioController::triggerRedo() { triggerKritaAction(QStringLiteral("edit_redo")); }
void TouchStudioController::triggerSave() { closePopover(); triggerKritaAction(QStringLiteral("file_save")); }
void TouchStudioController::triggerExport() { closePopover(); triggerKritaAction(QStringLiteral("file_export_file")); }
void TouchStudioController::triggerClearLayer() { closePopover(); triggerKritaAction(QStringLiteral("clear")); }
void TouchStudioController::triggerFlipCanvas() { closePopover(); triggerKritaAction(QStringLiteral("mirror_canvas")); }
void TouchStudioController::triggerResetView() { closePopover(); triggerKritaAction(QStringLiteral("reset_display")); }
void TouchStudioController::triggerGallery() { closePopover(); triggerKritaAction(QStringLiteral("file_close")); }

void TouchStudioController::toggleLayersPanel() { togglePopover(QStringLiteral("layers")); }
void TouchStudioController::toggleBrushPanel() { togglePopover(QStringLiteral("brushes")); }
void TouchStudioController::toggleColorPanel() { togglePopover(QStringLiteral("color")); }
void TouchStudioController::toggleAdjustmentsPanel() { togglePopover(QStringLiteral("adjustments")); }
void TouchStudioController::toggleToolsPanel() { togglePopover(QStringLiteral("tools")); }
void TouchStudioController::toggleSizePopover() { togglePopover(QStringLiteral("size")); }
void TouchStudioController::toggleOpacityPopover() { togglePopover(QStringLiteral("opacity")); }
void TouchStudioController::toggleRadialMenu() { togglePopover(QStringLiteral("radial")); }
void TouchStudioController::toggleUndoHistoryPopover()
{
    refreshUndoHistory();
    togglePopover(QStringLiteral("history"));
}

void TouchStudioController::reconnectUndoSignals()
{
    if (m_undoIdxConn) {
        QObject::disconnect(m_undoIdxConn);
    }
    if (m_undoCleanConn) {
        QObject::disconnect(m_undoCleanConn);
    }
    KisDocument *doc = m_viewManager ? m_viewManager->document() : nullptr;
    KUndo2Stack *stack = doc ? doc->undoStack() : nullptr;
    if (stack) {
        m_undoIdxConn = connect(stack, &KUndo2Stack::indexChanged,
                                this, [this](int) { refreshUndoHistory(); });
        m_undoCleanConn = connect(stack, &KUndo2Stack::cleanChanged,
                                  this, [this](bool) { refreshUndoHistory(); });
    }
}

void TouchStudioController::refreshUndoHistory()
{
    reconnectUndoSignals();
    m_undoHistory.clear();
    m_undoIndex = 0;

    KisDocument *doc = m_viewManager ? m_viewManager->document() : nullptr;
    KUndo2Stack *stack = doc ? doc->undoStack() : nullptr;
    if (stack) {
        const int count = stack->count();
        m_undoIndex = stack->index();
        // Newest action at top so user can tap straight to any recent step
        for (int i = count; i >= 1; --i) {
            QVariantMap entry;
            QString label = stack->text(i - 1);
            if (label.isEmpty()) {
                label = QStringLiteral("Action %1").arg(i);
            }
            entry.insert(QStringLiteral("index"), i);
            entry.insert(QStringLiteral("text"), label);
            entry.insert(QStringLiteral("isCurrent"), i == m_undoIndex);
            entry.insert(QStringLiteral("isUndone"), i > m_undoIndex);
            m_undoHistory.append(entry);
        }
        QVariantMap initEntry;
        initEntry.insert(QStringLiteral("index"), 0);
        initEntry.insert(QStringLiteral("text"), QStringLiteral("Initial Canvas"));
        initEntry.insert(QStringLiteral("isCurrent"), m_undoIndex == 0);
        initEntry.insert(QStringLiteral("isUndone"), false);
        m_undoHistory.append(initEntry);
    }
    Q_EMIT undoHistoryChanged();
}

void TouchStudioController::setUndoIndex(int idx)
{
    KisDocument *doc = m_viewManager ? m_viewManager->document() : nullptr;
    KUndo2Stack *stack = doc ? doc->undoStack() : nullptr;
    if (!stack) {
        return;
    }
    const int clamped = qBound(0, idx, stack->count());
    if (stack->index() != clamped) {
        stack->setIndex(clamped);
    }
    refreshUndoHistory();
}

void TouchStudioController::setToolOptionsVisible(bool visible)
{
    if (m_toolOptionsVisible == visible) {
        return;
    }
    m_toolOptionsVisible = visible;
    if (visible) {
        closePopover();
    }
    Q_EMIT toolOptionsVisibleChanged(visible);
}

void TouchStudioController::toggleToolOptions()
{
    setToolOptionsVisible(!m_toolOptionsVisible);
}

void TouchStudioController::setBrushSmoothing(const QString &mode)
{
    if (mode.isEmpty()) {
        return;
    }
    QString actionId;
    if (mode == QStringLiteral("none")) {
        actionId = QStringLiteral("set_no_brush_smoothing");
    } else if (mode == QStringLiteral("basic")) {
        actionId = QStringLiteral("set_simple_brush_smoothing");
    } else if (mode == QStringLiteral("weighted")) {
        actionId = QStringLiteral("set_weighted_brush_smoothing");
    } else if (mode == QStringLiteral("stabilizer")) {
        actionId = QStringLiteral("set_stabilizer_brush_smoothing");
    } else {
        return;
    }
    m_brushSmoothing = mode;
    triggerKritaAction(actionId);
    Q_EMIT brushSmoothingChanged();
}

void TouchStudioController::openBrushEditor()
{
    closePopover();
    triggerKritaAction(QStringLiteral("show_brush_editor"));
}

bool TouchStudioController::recordingTimeLapse() const
{
    if (QAction *a = findKritaAction(QStringLiteral("recorder_record_toggle"))) {
        return a->isChecked();
    }
    return false;
}

void TouchStudioController::toggleTimeLapseRecording()
{
    triggerKritaAction(QStringLiteral("recorder_record_toggle"));
    Q_EMIT recordingStateChanged();
}

void TouchStudioController::exportTimeLapse()
{
    closePopover();
    triggerKritaAction(QStringLiteral("recorder_export"));
}

void TouchStudioController::selectTransformMode(const QString &actionName)
{
    if (m_activeTool != QStringLiteral("transform")) {
        selectTransformTool();
    }
    m_activeTransformMode = actionName;
    triggerKritaAction(actionName);
    Q_EMIT activeToolChanged();
}

bool TouchStudioController::snapToAssistants() const
{
    if (QAction *a = findKritaAction(QStringLiteral("toggle_assistant"))) {
        return a->isChecked();
    }
    return false;
}

void TouchStudioController::toggleSnapToAssistants()
{
    triggerKritaAction(QStringLiteral("toggle_assistant"));
    Q_EMIT symmetryStateChanged();
}

bool TouchStudioController::mirrorHorizontal() const
{
    if (m_viewManager && m_viewManager->actionManager()) {
        if (QAction *a = m_viewManager->actionManager()->actionByName(QStringLiteral("hmirror_action"))) {
            return a->isChecked();
        }
    }
    return false;
}

bool TouchStudioController::mirrorVertical() const
{
    if (m_viewManager && m_viewManager->actionManager()) {
        if (QAction *a = m_viewManager->actionManager()->actionByName(QStringLiteral("vmirror_action"))) {
            return a->isChecked();
        }
    }
    return false;
}

bool TouchStudioController::wrapAroundMode() const
{
    if (m_viewManager && m_viewManager->actionManager()) {
        if (QAction *a = m_viewManager->actionManager()->actionByName(QStringLiteral("wrap_around_mode"))) {
            return a->isChecked();
        }
    }
    return false;
}

void TouchStudioController::toggleMirrorHorizontal()
{
    triggerKritaAction(QStringLiteral("hmirror_action"));
    Q_EMIT symmetryStateChanged();
}

void TouchStudioController::toggleMirrorVertical()
{
    triggerKritaAction(QStringLiteral("vmirror_action"));
    Q_EMIT symmetryStateChanged();
}

void TouchStudioController::toggleWrapAroundMode()
{
    triggerKritaAction(QStringLiteral("wrap_around_mode"));
    Q_EMIT symmetryStateChanged();
}

void TouchStudioController::selectMultibrushTool()
{
    closePopover();
    ensurePaintLayerActive();
    if (auto *rp = resourceProvider()) {
        rp->setEraserMode(false);
    }
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KritaShape/KisToolMultiBrush"));
    m_activeTool = QStringLiteral("multibrush");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::selectAssistantTool()
{
    closePopover();
    KoToolManager::instance()->switchToolRequested(QStringLiteral("KisAssistantTool"));
    m_activeTool = QStringLiteral("assistant");
    Q_EMIT activeToolChanged();
}

void TouchStudioController::toggleFavoriteBrush(const QString &presetName)
{
    if (presetName.isEmpty()) {
        return;
    }

    // Sync directly with Krita's native "My Favorites" tag so Tablet & Desktop stay unified
    KisTagSP favTag;
    if (m_tagModel) {
        const int tagRows = m_tagModel->rowCount();
        for (int i = 0; i < tagRows; ++i) {
            const QModelIndex idx = m_tagModel->index(i, 0);
            const QString tName = idx.data(Qt::DisplayRole).toString();
            KisTagSP candidate = m_tagModel->tagForIndex(idx);
            if (candidate && (candidate->url() == QStringLiteral("My Favorites")
                              || tName.contains(QStringLiteral("My Favorites"), Qt::CaseInsensitive))) {
                favTag = candidate;
                break;
            }
        }
    }

    if (favTag && m_presetModel) {
        int resId = -1;
        for (int i = 0; i < m_presetModel->rowCount(); ++i) {
            if (m_presetModel->index(i, KisAbstractResourceModel::Name).data(Qt::DisplayRole).toString() == presetName) {
                resId = m_presetModel->index(i, KisAbstractResourceModel::Id).data(Qt::DisplayRole).toInt();
                break;
            }
        }
        if (resId >= 0) {
            if (m_presetModel->isResourceTagged(favTag, resId)) {
                m_presetModel->untagResources(favTag, {resId});
            } else {
                m_presetModel->tagResources(favTag, {resId});
            }
            refreshBrushPresets();
            return;
        }
    }

    if (m_favoriteBrushes.contains(presetName)) {
        m_favoriteBrushes.removeAll(presetName);
    } else {
        m_favoriteBrushes.append(presetName);
    }
    saveConfig();
    refreshBrushPresets();
}

void TouchStudioController::setActivePaletteIndex(int idx)
{
    const int clamped = qBound(0, idx, qMax(0, m_customPalettes.size() - 1));
    if (m_activePaletteIndex == clamped) {
        return;
    }
    m_activePaletteIndex = clamped;
    saveConfig();
    Q_EMIT customPalettesChanged();
}

void TouchStudioController::createCustomPalette(const QString &name)
{
    const QString trimmed = name.trimmed().isEmpty()
                                ? QStringLiteral("Palette %1").arg(m_customPalettes.size() + 1)
                                : name.trimmed();
    QVariantMap pal;
    pal.insert(QStringLiteral("name"), trimmed);
    pal.insert(QStringLiteral("colors"), QVariantList{ foregroundColor().name(QColor::HexRgb).toUpper() });
    m_customPalettes.append(pal);
    m_activePaletteIndex = m_customPalettes.size() - 1;
    saveConfig();
    Q_EMIT customPalettesChanged();
}

void TouchStudioController::deleteActiveCustomPalette()
{
    if (m_customPalettes.size() <= 1 || m_activePaletteIndex < 0 || m_activePaletteIndex >= m_customPalettes.size()) {
        return;
    }
    m_customPalettes.removeAt(m_activePaletteIndex);
    m_activePaletteIndex = qBound(0, m_activePaletteIndex, m_customPalettes.size() - 1);
    saveConfig();
    Q_EMIT customPalettesChanged();
}

void TouchStudioController::addCurrentColorToPalette()
{
    if (m_activePaletteIndex < 0 || m_activePaletteIndex >= m_customPalettes.size()) {
        return;
    }
    QVariantMap pal = m_customPalettes[m_activePaletteIndex].toMap();
    QVariantList cols = pal.value(QStringLiteral("colors")).toList();
    const QString hex = foregroundColor().name(QColor::HexRgb).toUpper();
    if (!cols.contains(hex)) {
        cols.append(hex);
        pal.insert(QStringLiteral("colors"), cols);
        m_customPalettes[m_activePaletteIndex] = pal;
        saveConfig();
        Q_EMIT customPalettesChanged();
    }
}

void TouchStudioController::removeColorFromPalette(int colorIndex)
{
    if (m_activePaletteIndex < 0 || m_activePaletteIndex >= m_customPalettes.size()) {
        return;
    }
    QVariantMap pal = m_customPalettes[m_activePaletteIndex].toMap();
    QVariantList cols = pal.value(QStringLiteral("colors")).toList();
    if (colorIndex >= 0 && colorIndex < cols.size()) {
        cols.removeAt(colorIndex);
        pal.insert(QStringLiteral("colors"), cols);
        m_customPalettes[m_activePaletteIndex] = pal;
        saveConfig();
        Q_EMIT customPalettesChanged();
    }
}

void TouchStudioController::moveSideBar(int dx, int dy)
{
    m_sideBarOffsetX += dx;
    m_sideBarOffsetY += dy;
    saveConfig();
    Q_EMIT toolbarLayoutChanged();
}

void TouchStudioController::beginSideBarDrag(int globalX, int globalY)
{
    m_sideDragStartGlobalX = globalX;
    m_sideDragStartGlobalY = globalY;
    m_sideDragStartOffX = m_sideBarOffsetX;
    m_sideDragStartOffY = m_sideBarOffsetY;
}

void TouchStudioController::dragSideBarTo(int globalX, int globalY)
{
    const int newX = m_sideDragStartOffX + (globalX - m_sideDragStartGlobalX);
    const int newY = m_sideDragStartOffY + (globalY - m_sideDragStartGlobalY);
    if (newX == m_sideBarOffsetX && newY == m_sideBarOffsetY) {
        return;
    }
    m_sideBarOffsetX = newX;
    m_sideBarOffsetY = newY;
    saveConfig();
    Q_EMIT toolbarLayoutChanged();
}

void TouchStudioController::moveTopBar(int dy)
{
    m_topBarOffsetY += dy;
    saveConfig();
    Q_EMIT toolbarLayoutChanged();
}

void TouchStudioController::moveTopBarFree(int dx, int dy)
{
    KisMainWindow *mw = m_viewManager ? m_viewManager->mainWindow() : nullptr;
    if (!mw || mw->width() <= 0 || mw->height() <= 0) {
        return;
    }

    const int W = mw->width();
    const int H = mw->height();
    const bool compact = (W < 680);
    const int margin = compact ? 8 : 12;
    const int bottomSafeMargin = compact ? 28 : 18;
    const int topBarH = compact ? 48 : 54;
    const int sideDockW = compact ? 52 : 58;
    const int floatW = qMax(240, W - margin * 4);
    const int floatH = qMin(460, qMax(260, H - margin * 4 - bottomSafeMargin));

    // If currently docked to an edge, seed free-float position from current docked coordinates
    if (m_dockEdge != QStringLiteral("float")) {
        const bool wasVertical = (m_dockEdge == QStringLiteral("left") || m_dockEdge == QStringLiteral("right"));
        m_floatVertical = wasVertical;
        if (m_dockEdge == QStringLiteral("left")) {
            m_topBarOffsetX = margin;
            m_topBarOffsetY = margin;
        } else if (m_dockEdge == QStringLiteral("right")) {
            m_topBarOffsetX = W - sideDockW - margin;
            m_topBarOffsetY = margin;
        } else if (m_dockEdge == QStringLiteral("bottom")) {
            m_topBarOffsetX = margin;
            m_topBarOffsetY = H - topBarH - bottomSafeMargin;
        } else {
            m_topBarOffsetX = margin;
            m_topBarOffsetY = qBound(margin, margin + m_topBarOffsetY, qMax(margin, H - topBarH - bottomSafeMargin));
        }
        m_dockEdge = QStringLiteral("float");
    }

    const int barW = m_floatVertical ? sideDockW : floatW;
    const int barH = m_floatVertical ? floatH : topBarH;
    m_dockDragAccumX += dx;
    m_dockDragAccumY += dy;
    m_topBarOffsetX = qBound(margin, m_topBarOffsetX + dx, qMax(margin, W - barW - margin));
    m_topBarOffsetY = qBound(margin, m_topBarOffsetY + dy, qMax(margin, H - barH - bottomSafeMargin));

    // Compute live edge snap preview zone:
    // Free-float in the middle unless pulled into a Top / Bottom / Left / Right edge snap zone!
    const int snapBand = compact ? 26 : 34;
    const bool narrowHoriz = (!m_floatVertical && (W - barW) < 90);
    QString preview;
    if (m_topBarOffsetY <= margin + snapBand) {
        preview = QStringLiteral("top");
    } else if (m_topBarOffsetY + barH >= H - bottomSafeMargin - snapBand) {
        preview = QStringLiteral("bottom");
    } else if (narrowHoriz) {
        // On narrow phones, horizontal bar spans nearly full width; snap left/right only on deliberate horizontal pull
        if (m_dockDragAccumX >= 65) {
            preview = QStringLiteral("right");
        } else if (m_dockDragAccumX <= -45) {
            preview = QStringLiteral("left");
        }
    } else if (m_topBarOffsetX <= margin + snapBand) {
        preview = QStringLiteral("left");
    } else if (m_topBarOffsetX + barW >= W - margin - snapBand) {
        preview = QStringLiteral("right");
    }

    if (m_snapPreviewEdge != preview) {
        m_snapPreviewEdge = preview;
        Q_EMIT snapPreviewChanged();
    }
    Q_EMIT toolbarLayoutChanged();
}

void TouchStudioController::beginDockDrag(int globalX, int globalY)
{
    m_dockDragStartGlobalX = globalX;
    m_dockDragStartGlobalY = globalY;
    m_dockDragStartOffY = m_topBarOffsetY;
    m_dockDragAccumX = 0;
    m_dockDragAccumY = 0;
}

void TouchStudioController::dragDockTo(int globalX, int globalY)
{
    Q_UNUSED(globalX);
    if (m_dockEdge == QStringLiteral("top") || m_dockEdge == QStringLiteral("bottom")) {
        const int newOffY = m_dockDragStartOffY + (globalY - m_dockDragStartGlobalY);
        if (newOffY != m_topBarOffsetY) {
            m_topBarOffsetY = newOffY;
            Q_EMIT toolbarLayoutChanged();
        }
    }
}

void TouchStudioController::endDockDrag(int dx, int dy)
{
    Q_UNUSED(dx);
    Q_UNUSED(dy);
    const QString targetSnap = m_snapPreviewEdge;
    if (!m_snapPreviewEdge.isEmpty()) {
        m_snapPreviewEdge.clear();
        Q_EMIT snapPreviewChanged();
    }
    if (!targetSnap.isEmpty()) {
        setDockEdge(targetSnap);
        return;
    }
    saveConfig();
}

void TouchStudioController::setDockEdge(const QString &edge)
{
    QString normalized = edge.trimmed().toLower();
    if (normalized != QStringLiteral("top")
        && normalized != QStringLiteral("bottom")
        && normalized != QStringLiteral("left")
        && normalized != QStringLiteral("right")
        && normalized != QStringLiteral("float")) {
        normalized = QStringLiteral("top");
    }
    if (!m_snapPreviewEdge.isEmpty()) {
        m_snapPreviewEdge.clear();
        Q_EMIT snapPreviewChanged();
    }
    if (normalized == QStringLiteral("float")) {
        if (m_dockEdge != QStringLiteral("float")) {
            KisMainWindow *mw = m_viewManager ? m_viewManager->mainWindow() : nullptr;
            const int W = mw ? mw->width() : 400;
            const int H = mw ? mw->height() : 800;
            m_topBarOffsetX = qMax(24, W / 8);
            m_topBarOffsetY = qMax(72, H / 4);
        }
        m_dockEdge = normalized;
        saveConfig();
        Q_EMIT toolbarLayoutChanged();
        return;
    }
    m_dockEdge = normalized;
    m_topBarOffsetX = 0;
    m_topBarOffsetY = 0;
    saveConfig();
    Q_EMIT toolbarLayoutChanged();
}

void TouchStudioController::setFloatVertical(bool vertical)
{
    if (m_floatVertical == vertical && m_dockEdge == QStringLiteral("float")) {
        return;
    }
    m_floatVertical = vertical;
    if (m_dockEdge != QStringLiteral("float")) {
        setDockEdge(QStringLiteral("float"));
        return;
    }
    saveConfig();
    Q_EMIT toolbarLayoutChanged();
}

void TouchStudioController::toggleFloatOrientation()
{
    setFloatVertical(!m_floatVertical);
}

void TouchStudioController::snapDockFromGlobalPos(int globalX, int globalY)
{
    KisMainWindow *mw = m_viewManager ? m_viewManager->mainWindow() : nullptr;
    if (!mw || mw->width() <= 0 || mw->height() <= 0) {
        return;
    }
    const QPoint winPos = mw->mapFromGlobal(QPoint(globalX, globalY));
    const int W = mw->width();
    const int H = mw->height();
    const int edgeZone = qBound(72, W / 5, 160);
    if (winPos.y() < qBound(56, H / 6, 110)) {
        setDockEdge(QStringLiteral("top"));
    } else if (winPos.y() > H - qBound(56, H / 6, 110)) {
        setDockEdge(QStringLiteral("bottom"));
    } else if (winPos.x() < edgeZone) {
        setDockEdge(QStringLiteral("left"));
    } else if (winPos.x() > W - edgeZone) {
        setDockEdge(QStringLiteral("right"));
    }
}

void TouchStudioController::resetToolbarLayout()
{
    m_sideBarOffsetX = 0;
    m_sideBarOffsetY = 0;
    m_topBarOffsetX = 0;
    m_topBarOffsetY = 0;
    m_floatVertical = false;
    m_dockEdge = QStringLiteral("top");
    if (!m_snapPreviewEdge.isEmpty()) {
        m_snapPreviewEdge.clear();
        Q_EMIT snapPreviewChanged();
    }
    saveConfig();
    Q_EMIT toolbarLayoutChanged();
}

QVariantList TouchStudioController::animKeyframes() const
{
    QVariantList frames;
    if (m_viewManager && m_viewManager->activeNode()) {
        if (KisKeyframeChannel *ch = m_viewManager->activeNode()->getKeyframeChannel(KisKeyframeChannel::Raster.id())) {
            const QSet<int> times = ch->allKeyframeTimes();
            for (int t : times) {
                frames.append(t);
            }
        }
    }
    return frames;
}

void TouchStudioController::toggleAnimationPlayback()
{
    triggerKritaAction(QStringLiteral("toggle_playback"));
    QTimer::singleShot(120, this, &TouchStudioController::refreshAnimationState);
}

void TouchStudioController::animPrevFrame()
{
    triggerKritaAction(QStringLiteral("previous_frame"));
    QTimer::singleShot(120, this, &TouchStudioController::refreshAnimationState);
}

void TouchStudioController::animNextFrame()
{
    triggerKritaAction(QStringLiteral("next_frame"));
    QTimer::singleShot(120, this, &TouchStudioController::refreshAnimationState);
}

void TouchStudioController::animAddBlankFrame()
{
    triggerKritaAction(QStringLiteral("add_blank_frame"));
    QTimer::singleShot(150, this, [this]() {
        reconnectAnimationSignals();
        refreshAnimationState();
    });
}

void TouchStudioController::animDuplicateFrame()
{
    triggerKritaAction(QStringLiteral("add_duplicate_frame"));
    QTimer::singleShot(150, this, [this]() {
        reconnectAnimationSignals();
        refreshAnimationState();
    });
}

void TouchStudioController::animDeleteFrame()
{
    triggerKritaAction(QStringLiteral("remove_frames"));
    QTimer::singleShot(150, this, &TouchStudioController::refreshAnimationState);
}

void TouchStudioController::animToggleOnionSkin()
{
    triggerKritaAction(QStringLiteral("toggle_onion_skin"));
    QTimer::singleShot(100, this, &TouchStudioController::refreshAnimationState);
}

void TouchStudioController::animGoToFrame(int frame)
{
    if (m_viewManager && m_viewManager->image() && m_viewManager->image()->animationInterface()) {
        m_viewManager->image()->animationInterface()->requestTimeSwitchWithUndo(qMax(0, frame));
        QTimer::singleShot(100, this, &TouchStudioController::refreshAnimationState);
    }
}

void TouchStudioController::animExportVideo()
{
    closePopover();
    triggerKritaAction(QStringLiteral("render_animation"));
}

void TouchStudioController::refreshAnimationState()
{
    if (m_viewManager && m_viewManager->actionManager()) {
        if (QAction *act = m_viewManager->actionManager()->actionByName(QStringLiteral("toggle_playback"))) {
            m_animPlaying = act->isChecked();
        }
    }
    Q_EMIT animationStateChanged();
}

// --- Gallery / Document Creation (deferred off QML touch stack to prevent crash) ---

void TouchStudioController::createQuickCanvas(int width, int height, double dpi, const QString &name)
{
    createCustomCanvas(width, height, dpi, name, QStringLiteral("white"));
}

void TouchStudioController::createCustomCanvas(int width, int height, double dpi, const QString &name, const QString &bgMode)
{
    const int safeW = qBound(64, width, 8192);
    const int safeH = qBound(64, height, 8192);
    const double safeDpi = qBound(72.0, dpi, 600.0);
    const QString safeName = name.isEmpty() ? QStringLiteral("Untitled") : name;

    QTimer::singleShot(0, this, [this, safeW, safeH, safeDpi, safeName, bgMode]() {
        if (!m_viewManager || !m_viewManager->mainWindow()) {
            return;
        }
        KisDocument *doc = KisPart::instance()->createDocument();
        if (!doc) {
            return;
        }
        const KoColorSpace *cs = KoColorSpaceRegistry::instance()->rgb8();
        QColor qbg = Qt::white;
        if (bgMode == QStringLiteral("dark")) {
            qbg = QColor(QStringLiteral("#1E1E24"));
        } else if (bgMode == QStringLiteral("transparent")) {
            qbg = QColor(0, 0, 0, 0);
        }
        KoColor bg(qbg, cs);
        if (bgMode == QStringLiteral("transparent")) {
            bg.setOpacity(quint8(0));
        }
        if (!doc->newImage(safeName, safeW, safeH, cs, bg, KisConfig::RASTER_LAYER, 1, QString(), safeDpi / 72.0)) {
            delete doc;
            return;
        }
        doc->setModified(false);
        KisPart::instance()->addDocument(doc);
        m_viewManager->mainWindow()->showDocument(doc);
    });
}

int TouchStudioController::canvasWidth() const
{
    if (m_viewManager && m_viewManager->image()) {
        return m_viewManager->image()->width();
    }
    return 0;
}

int TouchStudioController::canvasHeight() const
{
    if (m_viewManager && m_viewManager->image()) {
        return m_viewManager->image()->height();
    }
    return 0;
}

bool TouchStudioController::documentModified() const
{
    if (m_viewManager && m_viewManager->document()) {
        return m_viewManager->document()->isModified();
    }
    return false;
}

void TouchStudioController::resizeImage(int width, int height)
{
    if (!m_viewManager || !m_viewManager->image()) {
        return;
    }
    const int safeW = qBound(64, width, 8192);
    const int safeH = qBound(64, height, 8192);
    KisImageWSP img = m_viewManager->image();
    KisFilterStrategy *strategy = KisFilterStrategyRegistry::instance()->value(QStringLiteral("Bicubic"));
    img->scaleImage(QSize(safeW, safeH), img->xRes(), img->yRes(), strategy);
    Q_EMIT canvasInfoChanged();
}

void TouchStudioController::resizeCanvas(int width, int height)
{
    if (!m_viewManager || !m_viewManager->image()) {
        return;
    }
    const int safeW = qBound(64, width, 8192);
    const int safeH = qBound(64, height, 8192);
    KisImageWSP img = m_viewManager->image();
    const int dx = (img->width() - safeW) / 2;
    const int dy = (img->height() - safeH) / 2;
    img->resizeImage(QRect(dx, dy, safeW, safeH));
    Q_EMIT canvasInfoChanged();
}

void TouchStudioController::closeDocumentDiscarding()
{
    closePopover();
    if (m_viewManager && m_viewManager->document()) {
        m_viewManager->document()->setModified(false);
    }
    triggerKritaAction(QStringLiteral("file_close"));
}

void TouchStudioController::saveAndCloseDocument()
{
    closePopover();
    triggerKritaAction(QStringLiteral("file_save"));
    QTimer::singleShot(300, this, [this]() {
        if (m_viewManager && m_viewManager->document() && !m_viewManager->document()->isModified()) {
            triggerKritaAction(QStringLiteral("file_close"));
        }
    });
}

void TouchStudioController::flattenImageDirect()
{
    closePopover();
    if (!m_viewManager || !m_viewManager->image()) {
        return;
    }
    KisImageWSP img = m_viewManager->image();
    KisNodeSP active = m_viewManager->activeNode();
    if (!active) {
        active = img->rootLayer();
    }
    img->flatten(active);
    QTimer::singleShot(150, this, &TouchStudioController::refreshLayers);
}

void TouchStudioController::refreshRecoverableAutosaves()
{
    QVariantList list;
#ifdef Q_OS_ANDROID
    const QString backupPath = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation)
                               + QStringLiteral("/krita-backup");
#else
    const QString backupPath = QDir::homePath();
#endif
    QDir dir(backupPath);
    QStringList files = dir.entryList(QStringList() << QStringLiteral(".krita-*-*-autosave.kra"), QDir::Files | QDir::Hidden);
    files += dir.entryList(QStringList() << QStringLiteral("krita-*-*-autosave.kra"), QDir::Files);
    for (const QString &f : qAsConst(files)) {
        const QString fullPath = dir.absoluteFilePath(f);
        const QFileInfo fi(fullPath);
        if (!fi.exists() || fi.size() <= 0) {
            continue;
        }
        QVariantMap item;
        item.insert(QStringLiteral("path"), fullPath);
        item.insert(QStringLiteral("name"), fi.fileName());
        item.insert(QStringLiteral("modified"), fi.lastModified().toString(QStringLiteral("MMM d, hh:mm")));
        list.append(item);
    }
    m_recoverableAutosaves = list;
    Q_EMIT recoverableAutosavesChanged();
}

void TouchStudioController::recoverAutosave(int index)
{
    if (index < 0 || index >= m_recoverableAutosaves.size()) {
        return;
    }
    const QString path = m_recoverableAutosaves[index].toMap().value(QStringLiteral("path")).toString();
    if (path.isEmpty()) {
        return;
    }
    QTimer::singleShot(0, this, [this, path]() {
        if (m_viewManager && m_viewManager->mainWindow()) {
            m_viewManager->mainWindow()->openDocument(path, KisMainWindow::RecoveryFile);
            refreshRecoverableAutosaves();
        }
    });
}

void TouchStudioController::discardAllAutosaves()
{
    for (const QVariant &v : qAsConst(m_recoverableAutosaves)) {
        const QString path = v.toMap().value(QStringLiteral("path")).toString();
        if (!path.isEmpty()) {
            QFile::remove(path);
        }
    }
    refreshRecoverableAutosaves();
}

void TouchStudioController::createScreenSizeCanvas()
{
    int w = 2048;
    int h = 1536;
    if (m_viewManager && m_viewManager->mainWindow() && m_viewManager->mainWindow()->screen()) {
        QScreen *scr = m_viewManager->mainWindow()->screen();
        const QSize sz = scr->size() * scr->devicePixelRatio();
        if (sz.width() >= 600 && sz.height() >= 600) {
            w = qMin(sz.width(), 3840);
            h = qMin(sz.height(), 2560);
        }
    }
    createQuickCanvas(w, h, 300.0, QStringLiteral("Screen Canvas"));
}

void TouchStudioController::openFileDialog()
{
    QTimer::singleShot(0, this, [this]() { triggerKritaAction(QStringLiteral("file_open")); });
}

void TouchStudioController::openNewFileDialog()
{
    QTimer::singleShot(0, this, [this]() { triggerKritaAction(QStringLiteral("file_new")); });
}

void TouchStudioController::openRecentDocument(const QString &path)
{
    if (path.isEmpty()) {
        return;
    }
    QTimer::singleShot(0, this, [this, path]() {
        if (m_viewManager && m_viewManager->mainWindow()) {
            m_viewManager->mainWindow()->openDocument(path, KisMainWindow::None);
        }
    });
}

void TouchStudioController::refreshRecentDocuments()
{
    QVariantList list;
    KConfigGroup recentGroup = KSharedConfig::openConfig()->group(QStringLiteral("RecentFiles"));
    for (int i = 1; i <= 24; ++i) {
        const QString raw = recentGroup.readPathEntry(QStringLiteral("File%1").arg(i), QString());
        if (raw.isEmpty()) {
            continue;
        }
        const QUrl url = QUrl::fromUserInput(raw);
        const QString path = url.isLocalFile() ? url.toLocalFile() : raw;
        QString title = recentGroup.readEntry(QStringLiteral("Name%1").arg(i), QString());
        if (title.isEmpty()) {
            title = QFileInfo(path).fileName();
        }
        QVariantMap item;
        item.insert(QStringLiteral("title"), title);
        item.insert(QStringLiteral("path"), path);
        item.insert(QStringLiteral("ext"), QFileInfo(path).suffix().toUpper());
        list.append(item);
    }
    m_recentDocuments = list;
    ++m_docVersion;
    Q_EMIT recentDocumentsChanged();
}

QImage TouchStudioController::recentDocumentThumbnail(int index) const
{
    if (index < 0 || index >= m_recentDocuments.size()) {
        return QImage();
    }
    const QString path = m_recentDocuments[index].toMap().value(QStringLiteral("path")).toString();
    if (path.isEmpty() || !QFileInfo::exists(path)) {
        return QImage();
    }
    const QString ext = QFileInfo(path).suffix().toLower();
    if (ext == QStringLiteral("kra") || ext == QStringLiteral("krz") || ext == QStringLiteral("ora")) {
        QScopedPointer<KoStore> store(KoStore::createStore(path, KoStore::Read));
        if (store && !store->bad()) {
            const QStringList candidates = {
                QStringLiteral("preview.png"),
                QStringLiteral("mergedimage.png"),
                QStringLiteral("Thumbnails/thumbnail.png")
            };
            for (const QString &entry : candidates) {
                if (store->hasFile(entry) && store->open(entry)) {
                    QImage img;
                    img.loadFromData(store->read(store->size()));
                    store->close();
                    if (!img.isNull()) {
                        return img.scaled(240, 160, Qt::KeepAspectRatio, Qt::SmoothTransformation);
                    }
                }
            }
        }
    } else if (ext == QStringLiteral("png") || ext == QStringLiteral("jpg")
               || ext == QStringLiteral("jpeg") || ext == QStringLiteral("webp")) {
        QImage img(path);
        if (!img.isNull()) {
            return img.scaled(240, 160, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        }
    }
    return QImage();
}

// --- Layers Stack Management ---

KisNodeSP TouchStudioController::layerNodeAt(int index) const
{
    if (index < 0 || index >= m_layerNodes.size()) {
        return nullptr;
    }
    return m_layerNodes[index];
}

void TouchStudioController::collectLayerNodesRecursive(KisNodeSP parent, KisNodeSP active, int depth)
{
    if (!parent) {
        return;
    }
    const int count = parent->childCount();
    for (int i = count - 1; i >= 0; --i) {
        KisNodeSP node = parent->at(i);
        if (!node || node->isFakeNode()) {
            continue;
        }
        KisLayer *layer = qobject_cast<KisLayer *>(node.data());
        KisPaintLayer *paintLayer = qobject_cast<KisPaintLayer *>(node.data());
        const bool isGroup = qobject_cast<KisGroupLayer *>(node.data()) != nullptr;
        const bool isMask = qobject_cast<KisMask *>(node.data()) != nullptr;

        QVariantMap item;
        item.insert(QStringLiteral("name"), node->name());
        item.insert(QStringLiteral("visible"), node->visible());
        item.insert(QStringLiteral("opacity"), qRound(node->opacity() * 100.0 / 255.0));
        item.insert(QStringLiteral("blendMode"), node->compositeOpId());
        item.insert(QStringLiteral("alphaLocked"), paintLayer ? paintLayer->alphaLocked() : false);
        item.insert(QStringLiteral("clippingMask"), layer ? layer->alphaChannelDisabled() : false);
        item.insert(QStringLiteral("locked"), node->userLocked());
        item.insert(QStringLiteral("isActive"), node == active);
        item.insert(QStringLiteral("isGroup"), isGroup);
        item.insert(QStringLiteral("isMask"), isMask);
        item.insert(QStringLiteral("depth"), depth);

        m_layerNodes.append(node);
        m_layers.append(item);

        // Recurse into group layers and child masks (transparency/filter masks)
        if (node->childCount() > 0) {
            collectLayerNodesRecursive(node, active, qMin(depth + 1, 4));
        }
    }
}

void TouchStudioController::refreshLayers()
{
    m_layers.clear();
    m_layerNodes.clear();

    if (!m_viewManager || !m_viewManager->image()) {
        Q_EMIT layersChanged();
        return;
    }

    KisImageWSP image = m_viewManager->image();
    KisNodeSP root = image->rootLayer();
    KisNodeSP active = m_viewManager->activeNode();
    if (!root) {
        Q_EMIT layersChanged();
        return;
    }

    // Collect top-to-bottom recursively (Procreate/Krita visual order with groups & masks)
    collectLayerNodesRecursive(root, active, 0);
    ++m_layerVersion;
    Q_EMIT layersChanged();
}

QImage TouchStudioController::layerThumbnail(int index) const
{
    KisNodeSP node = layerNodeAt(index);
    if (!node) {
        return QImage();
    }
    return node->createThumbnail(72, 72);
}

void TouchStudioController::addPaintLayer()
{
    triggerKritaAction(QStringLiteral("add_new_paint_layer"));
    refreshLayers();
}

void TouchStudioController::addGroupLayer()
{
    triggerKritaAction(QStringLiteral("add_new_group_layer"));
    refreshLayers();
}

void TouchStudioController::addTransparencyMask()
{
    triggerKritaAction(QStringLiteral("add_new_transparency_mask"));
    refreshLayers();
}

void TouchStudioController::selectLayerOpaque()
{
    triggerKritaAction(QStringLiteral("selectopaque"));
}

void TouchStudioController::invertActiveLayer()
{
    triggerKritaAction(QStringLiteral("krita_filter_invert"));
    QTimer::singleShot(150, this, &TouchStudioController::refreshLayers);
}

void TouchStudioController::selectLayer(int index)
{
    KisNodeSP node = layerNodeAt(index);
    if (!node || !m_viewManager || !m_viewManager->nodeManager()) {
        return;
    }
    m_viewManager->nodeManager()->slotUiActivatedNode(node);
    refreshLayers();
}

void TouchStudioController::renameLayer(int index, const QString &newName)
{
    KisNodeSP node = layerNodeAt(index);
    const QString trimmed = newName.trimmed();
    if (!node || trimmed.isEmpty()) {
        return;
    }
    node->setName(trimmed);
    refreshLayers();
}

void TouchStudioController::toggleLayerVisibility(int index)
{
    KisNodeSP node = layerNodeAt(index);
    if (!node) {
        return;
    }
    node->setVisible(!node->visible());
    node->setDirty();
    refreshLayers();
}

void TouchStudioController::setLayerOpacity(int index, qreal opacity01)
{
    KisNodeSP node = layerNodeAt(index);
    if (!node) {
        return;
    }
    const quint8 val = quint8(qBound(0, qRound(opacity01 * 255.0), 255));
    node->setOpacity(val);
    node->setDirty();
    refreshLayers();
}

void TouchStudioController::setLayerBlendMode(int index, const QString &compositeOpId)
{
    KisNodeSP node = layerNodeAt(index);
    if (!node || compositeOpId.isEmpty()) {
        return;
    }
    node->setCompositeOpId(compositeOpId);
    node->setDirty();
    refreshLayers();
}

void TouchStudioController::toggleLayerAlphaLock(int index)
{
    KisNodeSP node = layerNodeAt(index);
    if (auto *paintLayer = qobject_cast<KisPaintLayer *>(node.data())) {
        paintLayer->setAlphaLocked(!paintLayer->alphaLocked());
        refreshLayers();
    }
}

void TouchStudioController::toggleLayerClippingMask(int index)
{
    KisNodeSP node = layerNodeAt(index);
    auto *layer = qobject_cast<KisLayer *>(node.data());
    if (!layer || !m_viewManager || !m_viewManager->image()) {
        return;
    }

    // If layer sits directly under root (not inside a clipping group), Krita's Inherit Alpha
    // is a visual no-op over an opaque background. Wrap via Krita's native Quick Clipping Group!
    KisNodeSP root = m_viewManager->image()->rootLayer();
    if (!layer->alphaChannelDisabled() && node->parent() == root) {
        if (m_viewManager->nodeManager()) {
            m_viewManager->nodeManager()->slotUiActivatedNode(node);
        }
        triggerKritaAction(QStringLiteral("create_quick_clipping_group"));
        QTimer::singleShot(80, this, &TouchStudioController::refreshLayers);
        return;
    }

    layer->disableAlphaChannel(!layer->alphaChannelDisabled());
    layer->setDirty();
    refreshLayers();
}

void TouchStudioController::toggleLayerLock(int index)
{
    KisNodeSP node = layerNodeAt(index);
    if (!node) {
        return;
    }
    node->setUserLocked(!node->userLocked());
    refreshLayers();
}

void TouchStudioController::duplicateActiveLayer()
{
    if (m_viewManager && m_viewManager->nodeManager()) {
        m_viewManager->nodeManager()->duplicateActiveNode();
        refreshLayers();
    }
}

void TouchStudioController::mergeActiveLayerDown()
{
    triggerKritaAction(QStringLiteral("merge_layer"));
    refreshLayers();
}

void TouchStudioController::deleteActiveLayer()
{
    if (m_viewManager && m_viewManager->nodeManager() && m_layerNodes.size() > 1) {
        m_viewManager->nodeManager()->removeNode();
        refreshLayers();
    }
}

void TouchStudioController::moveActiveLayerUp()
{
    triggerKritaAction(QStringLiteral("move_layer_up"));
    refreshLayers();
}

void TouchStudioController::moveActiveLayerDown()
{
    triggerKritaAction(QStringLiteral("move_layer_down"));
    refreshLayers();
}

// --- Brush Library Management ---

void TouchStudioController::refreshBrushTags()
{
    QStringList tags;
    tags.append(QStringLiteral("Favorites"));
    tags.append(QStringLiteral("All"));
    if (m_tagModel) {
        const int rows = m_tagModel->rowCount();
        for (int i = 0; i < rows; ++i) {
            const QModelIndex idx = m_tagModel->index(i, 0);
            const QString name = idx.data(Qt::DisplayRole).toString();
            if (!name.isEmpty()
                && name != QStringLiteral("All")
                && name != QStringLiteral("Favorites")
                && !name.contains(QStringLiteral("My Favorites"), Qt::CaseInsensitive)
                && !tags.contains(name)) {
                tags.append(name);
            }
        }
    }
    m_brushTags = tags;
    if (m_selectedBrushTag.isEmpty() || !m_brushTags.contains(m_selectedBrushTag)) {
        m_selectedBrushTag = QStringLiteral("All");
    }
    Q_EMIT brushTagsChanged();
    Q_EMIT selectedBrushTagChanged();
}

void TouchStudioController::setSelectedBrushTag(const QString &tag)
{
    if (m_selectedBrushTag == tag) {
        return;
    }
    m_selectedBrushTag = tag;
    Q_EMIT selectedBrushTagChanged();
    refreshBrushPresets();
}

void TouchStudioController::setBrushSearchQuery(const QString &query)
{
    if (m_brushSearchQuery == query) {
        return;
    }
    m_brushSearchQuery = query;
    Q_EMIT brushSearchQueryChanged();
    refreshBrushPresets();
}

void TouchStudioController::refreshBrushPresets()
{
    m_brushPresets.clear();
    m_presetModelRows.clear();

    if (!m_presetModel) {
        Q_EMIT brushPresetsChanged();
        return;
    }

    const bool favoritesOnly = (m_selectedBrushTag == QStringLiteral("Favorites"));
    KisTagSP favTag;
    KisTagSP tagObj;
    if (m_tagModel) {
        const int tagRows = m_tagModel->rowCount();
        for (int i = 0; i < tagRows; ++i) {
            const QModelIndex idx = m_tagModel->index(i, 0);
            const QString tName = idx.data(Qt::DisplayRole).toString();
            KisTagSP candidate = m_tagModel->tagForIndex(idx);
            if (!favTag && candidate && (candidate->url() == QStringLiteral("My Favorites")
                                         || tName.contains(QStringLiteral("My Favorites"), Qt::CaseInsensitive))) {
                favTag = candidate;
            }
            if (!favoritesOnly && m_selectedBrushTag != QStringLiteral("All") && tName == m_selectedBrushTag) {
                tagObj = candidate;
            }
        }
    }
    m_presetModel->setTagFilter(favoritesOnly ? favTag : tagObj);
    m_presetModel->setSearchText(m_brushSearchQuery);

    const int count = qMin(m_presetModel->rowCount(), favoritesOnly ? 400 : 120);
    for (int i = 0; i < count; ++i) {
        const QModelIndex nameIdx = m_presetModel->index(i, KisAbstractResourceModel::Name);
        const QString name = nameIdx.data(Qt::DisplayRole).toString();
        const int resId = m_presetModel->index(i, KisAbstractResourceModel::Id).data(Qt::DisplayRole).toInt();
        const bool isFav = favTag ? m_presetModel->isResourceTagged(favTag, resId)
                                  : m_favoriteBrushes.contains(name);
        if (favoritesOnly && !favTag && !isFav) {
            continue;
        }
        QVariantMap item;
        item.insert(QStringLiteral("name"), name);
        item.insert(QStringLiteral("row"), i);
        item.insert(QStringLiteral("active"), name == m_currentPresetName);
        item.insert(QStringLiteral("favorite"), isFav);
        m_brushPresets.append(item);
        m_presetModelRows.append(i);
    }

    ++m_brushVersion;
    Q_EMIT brushPresetsChanged();
}

QImage TouchStudioController::brushPresetThumbnail(int modelRow) const
{
    if (!m_presetModel || modelRow < 0 || modelRow >= m_presetModel->rowCount()) {
        return QImage();
    }
    const QModelIndex largeIdx = m_presetModel->index(modelRow, KisAbstractResourceModel::LargeThumbnail);
    QVariant v = largeIdx.data(Qt::DecorationRole);
    if (!v.isValid()) {
        v = largeIdx.data(Qt::DisplayRole);
    }
    if (v.canConvert<QImage>()) {
        QImage img = v.value<QImage>();
        if (!img.isNull()) {
            return img;
        }
    }
    const QModelIndex thumbIdx = m_presetModel->index(modelRow, KisAbstractResourceModel::Thumbnail);
    QVariant tv = thumbIdx.data(Qt::DecorationRole);
    if (!tv.isValid()) {
        tv = thumbIdx.data(Qt::DisplayRole);
    }
    if (tv.canConvert<QImage>()) {
        QImage img = tv.value<QImage>();
        if (!img.isNull()) {
            return img;
        }
    }
    KoResourceSP res = m_presetModel->resourceForIndex(m_presetModel->index(modelRow, 0));
    if (res) {
        return res->image();
    }
    return QImage();
}

void TouchStudioController::selectBrushPreset(int index)
{
    if (!m_presetModel || !resourceProvider() || index < 0 || index >= m_presetModelRows.size()) {
        return;
    }
    const QModelIndex modelIdx = m_presetModel->index(m_presetModelRows[index], 0);
    KoResourceSP res = m_presetModel->resourceForIndex(modelIdx);
    KisPaintOpPresetSP preset = res.dynamicCast<KisPaintOpPreset>();
    if (!preset) {
        return;
    }
    resourceProvider()->setPaintOpPreset(preset);
    refreshBrushPresets();
}

// --- Resource Sync ---

void TouchStudioController::syncFromResourceProvider()
{
    if (auto *rp = resourceProvider()) {
        if (auto preset = rp->currentPreset()) {
            m_currentPresetName = preset->name();
        }
    }
    slotActiveToolChanged();
    refreshLayers();
    reconnectAnimationSignals();
    refreshAnimationState();
    Q_EMIT brushSizeChanged();
    Q_EMIT brushOpacityChanged();
    Q_EMIT brushFlowChanged();
    Q_EMIT foregroundColorChanged();
    Q_EMIT currentPresetNameChanged();
    Q_EMIT canvasInfoChanged();
}

void TouchStudioController::slotFGColorChanged(const KoColor &color)
{
    // When dragging inside ColorPopover, commitRecentColor() is called on touch release.
    // For external changes (e.g. Eyedropper on canvas), debounce so only final color is recorded.
    if (m_activePopover != QStringLiteral("color") && m_recentColorDebounce) {
        m_pendingRecentColor = color.toQColor();
        m_recentColorDebounce->start();
    }
    // Procreate / Infinite Painter / CSP ergonomic: auto-return to previous drawing tool
    // briefly after sampling a color with Eyedropper so artist never gets stuck in Eyedropper!
    if (m_activeTool == QStringLiteral("eyedropper") && m_activePopover.isEmpty()) {
        if (!m_eyedropperReturnTimer) {
            m_eyedropperReturnTimer = new QTimer(this);
            m_eyedropperReturnTimer->setSingleShot(true);
            m_eyedropperReturnTimer->setInterval(260);
            connect(m_eyedropperReturnTimer, &QTimer::timeout,
                    this, &TouchStudioController::returnFromEyedropper);
        }
        m_eyedropperReturnTimer->start();
    }
    Q_EMIT foregroundColorChanged();
}

void TouchStudioController::slotOpacityChanged(qreal)
{
    Q_EMIT brushOpacityChanged();
}

void TouchStudioController::slotResourceChanged(int key, const QVariant &)
{
    if (key == KoCanvasResource::Size) {
        Q_EMIT brushSizeChanged();
    } else if (key == KoCanvasResource::Opacity) {
        Q_EMIT brushOpacityChanged();
    } else if (key == KoCanvasResource::Flow) {
        Q_EMIT brushFlowChanged();
    } else if (key == KoCanvasResource::EraserMode) {
        slotActiveToolChanged();
    }
}

void TouchStudioController::slotActiveToolChanged()
{
    const QString id = KoToolManager::instance()->activeToolId();
    QString nextTool = m_activeTool;
    if (id == QStringLiteral("KritaShape/KisToolBrush")) {
        if (eraserMode()) {
            nextTool = QStringLiteral("eraser");
        } else if (m_activeTool != QStringLiteral("smudge")) {
            nextTool = QStringLiteral("brush");
        }
    } else if (id == QStringLiteral("KritaSelected/KisToolColorSampler")) {
        nextTool = QStringLiteral("eyedropper");
    } else if (id == QStringLiteral("KritaFill/KisToolFill")) {
        nextTool = QStringLiteral("fill");
    } else if (id.contains(QStringLiteral("Select"))) {
        nextTool = QStringLiteral("selection");
    } else if (id == QStringLiteral("KisToolTransform")) {
        nextTool = QStringLiteral("transform");
    } else if (id == QStringLiteral("KisToolCrop")) {
        nextTool = QStringLiteral("crop");
    } else if (id == QStringLiteral("KritaShape/KisToolMultiBrush")) {
        nextTool = QStringLiteral("multibrush");
    } else if (id == QStringLiteral("KisAssistantTool")) {
        nextTool = QStringLiteral("assistant");
    } else if (id == QStringLiteral("ToolReferenceImages")) {
        nextTool = QStringLiteral("reference");
    } else if (id == QStringLiteral("SvgTextTool")) {
        nextTool = QStringLiteral("text");
    }
    if (nextTool != m_activeTool) {
        m_activeTool = nextTool;
        Q_EMIT activeToolChanged();
    }
}

QAction *TouchStudioController::findKritaAction(const QString &actionName) const
{
    if (!m_viewManager) {
        return nullptr;
    }
    if (m_viewManager->actionManager()) {
        if (QAction *action = m_viewManager->actionManager()->actionByName(actionName)) {
            return action;
        }
    }
    if (m_viewManager->actionCollection()) {
        if (QAction *action = m_viewManager->actionCollection()->action(actionName)) {
            return action;
        }
    }
    return nullptr;
}

void TouchStudioController::triggerKritaAction(const QString &actionName)
{
    if (QAction *action = findKritaAction(actionName)) {
        action->trigger();
    }
}
