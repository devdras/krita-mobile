/*
 * SPDX-FileCopyrightText: 2026 Krita Mobile Touch Studio Contributors
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */

#ifndef TOUCHSTUDIOCONTROLLER_H
#define TOUCHSTUDIOCONTROLLER_H

#include <QColor>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVector>

#include <KoColor.h>
#include <kis_types.h>

class QAction;
class KisViewManager;
class KisCanvasResourceProvider;
class KisTagFilterResourceProxyModel;
class KisTagModel;

/**
 * QML-facing facade isolating all Touch Studio HUD state and actions
 * from QMainWindow so the same QML UI can drop into a future full-QML canvas.
 */
class TouchStudioController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool touchStudioEnabled READ touchStudioEnabled WRITE setTouchStudioEnabled NOTIFY touchStudioEnabledChanged)
    Q_PROPERTY(bool hudVisible READ hudVisible WRITE setHudVisible NOTIFY hudVisibleChanged)
    Q_PROPERTY(bool leftHanded READ leftHanded WRITE setLeftHanded NOTIFY leftHandedChanged)
    Q_PROPERTY(bool fingerPainting READ fingerPainting WRITE setFingerPainting NOTIFY fingerPaintingChanged)
    Q_PROPERTY(bool animationAssistVisible READ animationAssistVisible WRITE setAnimationAssistVisible NOTIFY animationAssistVisibleChanged)
    Q_PROPERTY(bool toolOptionsVisible READ toolOptionsVisible WRITE setToolOptionsVisible NOTIFY toolOptionsVisibleChanged)
    Q_PROPERTY(QString brushSmoothing READ brushSmoothing WRITE setBrushSmoothing NOTIFY brushSmoothingChanged)
    Q_PROPERTY(bool recordingTimeLapse READ recordingTimeLapse NOTIFY recordingStateChanged)
    Q_PROPERTY(QString activePopover READ activePopover WRITE setActivePopover NOTIFY activePopoverChanged)
    Q_PROPERTY(bool wrenchOpen READ wrenchOpen WRITE setWrenchOpen NOTIFY activePopoverChanged)

    Q_PROPERTY(qreal brushSize READ brushSize WRITE setBrushSize NOTIFY brushSizeChanged)
    Q_PROPERTY(qreal brushSizeNorm READ brushSizeNorm WRITE setBrushSizeNorm NOTIFY brushSizeChanged)
    Q_PROPERTY(qreal brushOpacity READ brushOpacity WRITE setBrushOpacity NOTIFY brushOpacityChanged)
    Q_PROPERTY(qreal brushFlow READ brushFlow WRITE setBrushFlow NOTIFY brushFlowChanged)
    Q_PROPERTY(QColor foregroundColor READ foregroundColor WRITE setForegroundColor NOTIFY foregroundColorChanged)
    Q_PROPERTY(QVariantList recentColors READ recentColors NOTIFY recentColorsChanged)
    Q_PROPERTY(QString activeTool READ activeTool NOTIFY activeToolChanged)
    Q_PROPERTY(QString activeSelectionToolId READ activeSelectionToolId NOTIFY activeToolChanged)
    Q_PROPERTY(QString activeSelectionBooleanMode READ activeSelectionBooleanMode NOTIFY activeToolChanged)
    Q_PROPERTY(QString activeTransformMode READ activeTransformMode NOTIFY activeToolChanged)
    Q_PROPERTY(QString activeNativeToolId READ activeNativeToolId NOTIFY activeToolChanged)
    Q_PROPERTY(bool snapToAssistants READ snapToAssistants NOTIFY symmetryStateChanged)
    Q_PROPERTY(bool eraserMode READ eraserMode NOTIFY activeToolChanged)
    Q_PROPERTY(QString currentPresetName READ currentPresetName NOTIFY currentPresetNameChanged)

    Q_PROPERTY(QVariantList recentDocuments READ recentDocuments NOTIFY recentDocumentsChanged)
    Q_PROPERTY(QVariantList recoverableAutosaves READ recoverableAutosaves NOTIFY recoverableAutosavesChanged)
    Q_PROPERTY(int docVersion READ docVersion NOTIFY recentDocumentsChanged)
    Q_PROPERTY(int canvasWidth READ canvasWidth NOTIFY canvasInfoChanged)
    Q_PROPERTY(int canvasHeight READ canvasHeight NOTIFY canvasInfoChanged)
    Q_PROPERTY(bool documentModified READ documentModified NOTIFY canvasInfoChanged)
    Q_PROPERTY(QVariantList layers READ layers NOTIFY layersChanged)
    Q_PROPERTY(int layerVersion READ layerVersion NOTIFY layersChanged)
    Q_PROPERTY(QStringList brushTags READ brushTags NOTIFY brushTagsChanged)
    Q_PROPERTY(QString selectedBrushTag READ selectedBrushTag WRITE setSelectedBrushTag NOTIFY selectedBrushTagChanged)
    Q_PROPERTY(QString brushSearchQuery READ brushSearchQuery WRITE setBrushSearchQuery NOTIFY brushSearchQueryChanged)
    Q_PROPERTY(QVariantList brushPresets READ brushPresets NOTIFY brushPresetsChanged)
    Q_PROPERTY(int brushVersion READ brushVersion NOTIFY brushPresetsChanged)

    // Custom Color Palettes
    Q_PROPERTY(QVariantList customPalettes READ customPalettes NOTIFY customPalettesChanged)
    Q_PROPERTY(int activePaletteIndex READ activePaletteIndex WRITE setActivePaletteIndex NOTIFY customPalettesChanged)

    // Symmetry / Mirror states
    Q_PROPERTY(bool mirrorHorizontal READ mirrorHorizontal NOTIFY symmetryStateChanged)
    Q_PROPERTY(bool mirrorVertical READ mirrorVertical NOTIFY symmetryStateChanged)
    Q_PROPERTY(bool wrapAroundMode READ wrapAroundMode NOTIFY symmetryStateChanged)

    // Draggable toolbar layout & movable dock edge ("top" | "bottom" | "left" | "right" | "float")
    Q_PROPERTY(int sideBarOffsetX READ sideBarOffsetX NOTIFY toolbarLayoutChanged)
    Q_PROPERTY(int sideBarOffsetY READ sideBarOffsetY NOTIFY toolbarLayoutChanged)
    Q_PROPERTY(int topBarOffsetX READ topBarOffsetX NOTIFY toolbarLayoutChanged)
    Q_PROPERTY(int topBarOffsetY READ topBarOffsetY NOTIFY toolbarLayoutChanged)
    Q_PROPERTY(QString dockEdge READ dockEdge WRITE setDockEdge NOTIFY toolbarLayoutChanged)
    Q_PROPERTY(bool floatVertical READ floatVertical WRITE setFloatVertical NOTIFY toolbarLayoutChanged)
    Q_PROPERTY(QString snapPreviewEdge READ snapPreviewEdge NOTIFY snapPreviewChanged)

    // Undo History (select specific action to undo/redo)
    Q_PROPERTY(QVariantList undoHistory READ undoHistory NOTIFY undoHistoryChanged)
    Q_PROPERTY(int undoIndex READ undoIndex NOTIFY undoHistoryChanged)

    // Animation Assist
    Q_PROPERTY(int animCurrentFrame READ animCurrentFrame NOTIFY animationStateChanged)
    Q_PROPERTY(int animFps READ animFps WRITE setAnimFps NOTIFY animationStateChanged)
    Q_PROPERTY(bool animPlaying READ animPlaying NOTIFY animationStateChanged)
    Q_PROPERTY(bool animOnionSkin READ animOnionSkin NOTIFY animationStateChanged)
    Q_PROPERTY(QVariantList animKeyframes READ animKeyframes NOTIFY animationStateChanged)

public:
    explicit TouchStudioController(KisViewManager *viewManager, QObject *parent = nullptr);
    ~TouchStudioController() override = default;

    bool touchStudioEnabled() const { return m_touchStudioEnabled; }
    void setTouchStudioEnabled(bool enabled);

    bool hudVisible() const { return m_hudVisible; }
    void setHudVisible(bool visible);

    bool leftHanded() const { return m_leftHanded; }
    void setLeftHanded(bool left);

    bool fingerPainting() const { return m_fingerPainting; }
    void setFingerPainting(bool enabled);

    bool animationAssistVisible() const { return m_animationAssistVisible; }
    void setAnimationAssistVisible(bool visible);

    bool toolOptionsVisible() const { return m_toolOptionsVisible; }
    void setToolOptionsVisible(bool visible);

    QString brushSmoothing() const { return m_brushSmoothing; }
    void setBrushSmoothing(const QString &mode);

    bool recordingTimeLapse() const;

    int animCurrentFrame() const;
    int animFps() const;
    void setAnimFps(int fps);
    bool animPlaying() const { return m_animPlaying; }
    bool animOnionSkin() const;

    QString activePopover() const { return m_activePopover; }
    void setActivePopover(const QString &popover);
    void togglePopover(const QString &popover);

    bool wrenchOpen() const { return m_activePopover == QStringLiteral("wrench"); }
    void setWrenchOpen(bool open);

    qreal brushSize() const;
    void setBrushSize(qreal px);

    qreal brushSizeNorm() const;
    void setBrushSizeNorm(qreal norm);

    qreal brushOpacity() const;
    void setBrushOpacity(qreal opacity);

    qreal brushFlow() const;
    void setBrushFlow(qreal flow);

    QColor foregroundColor() const;
    void setForegroundColor(const QColor &color);
    QVariantList recentColors() const { return m_recentColors; }

    QString activeTool() const { return m_activeTool; }
    QString activeSelectionToolId() const { return m_activeSelectionToolId; }
    QString activeSelectionBooleanMode() const { return m_activeSelectionBooleanMode; }
    QString activeTransformMode() const { return m_activeTransformMode; }
    QString activeNativeToolId() const { return m_activeNativeToolId; }
    bool snapToAssistants() const;
    bool eraserMode() const;
    QString currentPresetName() const { return m_currentPresetName; }

    QVariantList recentDocuments() const { return m_recentDocuments; }
    QVariantList recoverableAutosaves() const { return m_recoverableAutosaves; }
    int docVersion() const { return m_docVersion; }
    QImage recentDocumentThumbnail(int index) const;
    int canvasWidth() const;
    int canvasHeight() const;
    bool documentModified() const;

    QVariantList layers() const { return m_layers; }
    int layerVersion() const { return m_layerVersion; }
    QImage layerThumbnail(int index) const;

    int sideBarOffsetX() const { return m_sideBarOffsetX; }
    int sideBarOffsetY() const { return m_sideBarOffsetY; }
    int topBarOffsetX() const { return m_topBarOffsetX; }
    int topBarOffsetY() const { return m_topBarOffsetY; }
    QString dockEdge() const { return m_dockEdge; }
    void setDockEdge(const QString &edge);
    bool floatVertical() const { return m_floatVertical; }
    void setFloatVertical(bool vertical);
    QString snapPreviewEdge() const { return m_snapPreviewEdge; }

    QVariantList undoHistory() const { return m_undoHistory; }
    int undoIndex() const { return m_undoIndex; }

    QVariantList animKeyframes() const;
    QStringList brushTags() const { return m_brushTags; }
    QString selectedBrushTag() const { return m_selectedBrushTag; }
    void setSelectedBrushTag(const QString &tag);
    QString brushSearchQuery() const { return m_brushSearchQuery; }
    void setBrushSearchQuery(const QString &query);
    QVariantList brushPresets() const { return m_brushPresets; }
    int brushVersion() const { return m_brushVersion; }
    QImage brushPresetThumbnail(int modelRow) const;

    QVariantList customPalettes() const { return m_customPalettes; }
    int activePaletteIndex() const { return m_activePaletteIndex; }
    void setActivePaletteIndex(int idx);

    bool mirrorHorizontal() const;
    bool mirrorVertical() const;
    bool wrapAroundMode() const;

public Q_SLOTS:
    // Gallery / Document actions
    void createQuickCanvas(int width, int height, double dpi, const QString &name);
    void createCustomCanvas(int width, int height, double dpi, const QString &name, const QString &bgMode);
    void createScreenSizeCanvas();
    void openFileDialog();
    void openNewFileDialog();
    void openRecentDocument(const QString &path);
    void refreshRecentDocuments();
    void refreshRecoverableAutosaves();
    void recoverAutosave(int index);
    void discardAllAutosaves();
    void resizeImage(int width, int height);
    void resizeCanvas(int width, int height);
    void closeDocumentDiscarding();
    void saveAndCloseDocument();
    void flattenImageDirect();

    // Tool selection
    void selectBrush();
    void selectSmudge();
    void selectEraser();
    void selectEyedropper();
    void selectFillTool();
    void selectSelectionTool();
    void selectSelectionMode(const QString &toolId);
    void setSelectionBooleanMode(const QString &mode);
    void selectTransformTool();
    void selectCropTool();
    void selectReferenceTool();
    void selectTextTool();
    void selectNativeTool(const QString &toolId, const QString &touchToolKey);
    void commitCanvasTool();
    void cancelCanvasTool();
    void undoCanvasPoint();
    void toggleSnapToAssistants();

    // Generic action + Export/Canvas/Adjustments
    void triggerAction(const QString &actionName);
    void triggerUndo();
    void triggerRedo();
    void triggerSave();
    void triggerExport();
    void triggerClearLayer();
    void triggerFlipCanvas();
    void triggerResetView();
    void triggerGallery();

    // Popovers
    void toggleLayersPanel();
    void toggleBrushPanel();
    void toggleColorPanel();
    void toggleAdjustmentsPanel();
    void toggleToolsPanel();
    void toggleSizePopover();
    void toggleOpacityPopover();
    void toggleRadialMenu();
    void toggleUndoHistoryPopover();
    void toggleToolOptions();
    void closePopover();

    // Undo History navigation
    void refreshUndoHistory();
    void setUndoIndex(int idx);

    // Brush Editor & Time-Lapse Recorder
    void openBrushEditor();
    void toggleTimeLapseRecording();
    void exportTimeLapse();
    void selectTransformMode(const QString &actionName);

    // Symmetry & Infinite Painter-style Guides/Effects
    void toggleMirrorHorizontal();
    void toggleMirrorVertical();
    void toggleWrapAroundMode();
    void selectMultibrushTool();
    void selectAssistantTool();

    // Favorite Brushes
    void toggleFavoriteBrush(const QString &presetName);

    // Custom Palettes & Recent Colors
    void commitRecentColor();
    void createCustomPalette(const QString &name);
    void deleteActiveCustomPalette();
    void addCurrentColorToPalette();
    void removeColorFromPalette(int colorIndex);

    // Draggable toolbars (free-floating + live edge snap preview)
    void moveSideBar(int dx, int dy);
    void beginSideBarDrag(int globalX, int globalY);
    void dragSideBarTo(int globalX, int globalY);
    void moveTopBar(int dy);
    void moveTopBarFree(int dx, int dy);
    void beginDockDrag(int globalX, int globalY);
    void dragDockTo(int globalX, int globalY);
    void endDockDrag(int dx, int dy);
    void snapDockFromGlobalPos(int globalX, int globalY);
    void toggleFloatOrientation();
    void resetToolbarLayout();
    void requestUiRepaint() { Q_EMIT uiRepaintRequested(); }

    // Animation Assist
    void toggleAnimationPlayback();
    void animPrevFrame();
    void animNextFrame();
    void animAddBlankFrame();
    void animDuplicateFrame();
    void animDeleteFrame();
    void animToggleOnionSkin();
    void animGoToFrame(int frame);
    void animExportVideo();
    void refreshAnimationState();

    // Layers management
    void refreshLayers();
    void addPaintLayer();
    void addGroupLayer();
    void addTransparencyMask();
    void selectLayerOpaque();
    void invertActiveLayer();
    void selectLayer(int index);
    void renameLayer(int index, const QString &newName);
    void toggleLayerVisibility(int index);
    void setLayerOpacity(int index, qreal opacity01);
    void setLayerBlendMode(int index, const QString &compositeOpId);
    void toggleLayerAlphaLock(int index);
    void toggleLayerClippingMask(int index);
    void toggleLayerLock(int index);
    void duplicateActiveLayer();
    void mergeActiveLayerDown();
    void deleteActiveLayer();
    void moveActiveLayerUp();
    void moveActiveLayerDown();

    // Brush library management
    void refreshBrushTags();
    void refreshBrushPresets();
    void selectBrushPreset(int index);

    void syncFromResourceProvider();

Q_SIGNALS:
    void touchStudioEnabledChanged(bool enabled);
    void hudVisibleChanged(bool visible);
    void leftHandedChanged(bool leftHanded);
    void fingerPaintingChanged(bool enabled);
    void toolbarLayoutChanged();
    void snapPreviewChanged();
    void animationAssistVisibleChanged(bool visible);
    void toolOptionsVisibleChanged(bool visible);
    void brushSmoothingChanged();
    void recordingStateChanged();
    void animationStateChanged();
    void activePopoverChanged(const QString &popover);
    void brushSizeChanged();
    void brushOpacityChanged();
    void brushFlowChanged();
    void foregroundColorChanged();
    void recentColorsChanged();
    void activeToolChanged();
    void currentPresetNameChanged();
    void recentDocumentsChanged();
    void recoverableAutosavesChanged();
    void canvasInfoChanged();
    void layersChanged();
    void brushTagsChanged();
    void selectedBrushTagChanged();
    void brushSearchQueryChanged();
    void brushPresetsChanged();
    void customPalettesChanged();
    void symmetryStateChanged();
    void undoHistoryChanged();
    void uiRepaintRequested();

private Q_SLOTS:
    void slotFGColorChanged(const KoColor &color);
    void slotOpacityChanged(qreal opacity);
    void slotResourceChanged(int key, const QVariant &value);
    void slotActiveToolChanged();

private:
    KisCanvasResourceProvider *resourceProvider() const;
    QAction *findKritaAction(const QString &actionName) const;
    void triggerKritaAction(const QString &actionName);
    void collectLayerNodesRecursive(KisNodeSP parent, KisNodeSP active, int depth);
    void loadConfig();
    void saveConfig() const;
    void pushRecentColor(const QColor &color);
    void applyTabletInputDefaults();
    void ensurePaintLayerActive();
    void sendCanvasKey(int qtKey);
    void returnFromEyedropper();
    void reconnectAnimationSignals();
    void reconnectUndoSignals();
    KisPaintOpPresetSP findDefaultSmudgePreset() const;
    KisNodeSP layerNodeAt(int index) const;

    QPointer<KisViewManager> m_viewManager;
    bool m_touchStudioEnabled{true};
    bool m_hudVisible{true};
    bool m_leftHanded{false};
    bool m_fingerPainting{false};
    bool m_animationAssistVisible{false};
    bool m_toolOptionsVisible{false};
    QString m_brushSmoothing{QStringLiteral("basic")};
    bool m_animPlaying{false};
    QString m_activePopover;
    QString m_activeTool{QStringLiteral("brush")};
    QString m_previousDrawTool{QStringLiteral("brush")};
    QString m_activeSelectionToolId{QStringLiteral("KisToolSelectOutline")};
    QString m_activeSelectionBooleanMode{QStringLiteral("replace")};
    QString m_activeTransformMode{QStringLiteral("KisToolTransformFree")};
    QString m_activeNativeToolId;
    QTimer *m_eyedropperReturnTimer{nullptr};
    QString m_currentPresetName;
    QMetaObject::Connection m_animTimeConn;
    QMetaObject::Connection m_animAddConn;
    QMetaObject::Connection m_animRemConn;

    QVariantList m_recentColors;
    QColor m_pendingRecentColor;
    QTimer *m_recentColorDebounce{nullptr};
    QVariantList m_recentDocuments;
    QVariantList m_recoverableAutosaves;
    int m_docVersion{0};
    QVariantList m_layers;
    QVector<KisNodeWSP> m_layerNodes;
    int m_layerVersion{0};

    int m_sideBarOffsetX{0};
    int m_sideBarOffsetY{0};
    int m_topBarOffsetX{0};
    int m_topBarOffsetY{0};
    QString m_dockEdge{QStringLiteral("top")};
    bool m_floatVertical{false};
    QString m_snapPreviewEdge;

    int m_sideDragStartGlobalX{0};
    int m_sideDragStartGlobalY{0};
    int m_sideDragStartOffX{0};
    int m_sideDragStartOffY{0};
    int m_dockDragStartGlobalX{0};
    int m_dockDragStartGlobalY{0};
    int m_dockDragStartOffY{0};
    int m_dockDragAccumX{0};
    int m_dockDragAccumY{0};

    QVariantList m_undoHistory;
    int m_undoIndex{0};
    QMetaObject::Connection m_undoIdxConn;
    QMetaObject::Connection m_undoCleanConn;

    KisTagFilterResourceProxyModel *m_presetModel{nullptr};
    KisTagModel *m_tagModel{nullptr};
    QStringList m_brushTags;
    QString m_selectedBrushTag;
    QString m_brushSearchQuery;
    QVariantList m_brushPresets;
    QVector<int> m_presetModelRows;
    int m_brushVersion{0};
    QStringList m_favoriteBrushes;

    QVariantList m_customPalettes;
    int m_activePaletteIndex{0};

    KisPaintOpPresetSP m_lastBrushPreset;
    KisPaintOpPresetSP m_lastSmudgePreset;
    KisPaintOpPresetSP m_lastEraserPreset;
};

#endif // TOUCHSTUDIOCONTROLLER_H
