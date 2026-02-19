#pragma once

#include "../app/ProjectSession.h"
#include "../domain/LayerType.h"
#include "../domain/PixelPoint.h"
#include "../domain/SkinProject.h"
#include "../domain/SkinPart.h"
#include "../services/ProjectRepository.h"

#include <QObject>
#include <QImage>
#include <QTimer>

namespace skinlab {

class EditorPresenter : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hasProject READ hasProject NOTIFY projectChanged)
    Q_PROPERTY(QString projectName READ projectName NOTIFY projectChanged)
    Q_PROPERTY(QString projectPath READ projectPath NOTIFY projectChanged)
    Q_PROPERTY(QString projectFormat READ projectFormat NOTIFY projectChanged)
    Q_PROPERTY(QString modelType READ modelType NOTIFY projectChanged)
    Q_PROPERTY(QString textureDataUrl READ textureDataUrl NOTIFY textureChanged)
    Q_PROPERTY(QString activeTool READ activeTool NOTIFY toolChanged)
    Q_PROPERTY(int brushSize READ brushSize NOTIFY toolChanged)
    Q_PROPERTY(int brushOpacity READ brushOpacity NOTIFY toolChanged)
    Q_PROPERTY(int brushRounding READ brushRounding NOTIFY toolChanged)
    Q_PROPERTY(bool mirrorEnabled READ mirrorEnabled NOTIFY toolChanged)
    Q_PROPERTY(QString mirrorMode READ mirrorMode NOTIFY toolChanged)
    Q_PROPERTY(bool fillContiguous READ fillContiguous NOTIFY toolChanged)
    Q_PROPERTY(int tolerance READ tolerance NOTIFY toolChanged)
    Q_PROPERTY(QString activeLayer READ activeLayer NOTIFY layerStateChanged)
    Q_PROPERTY(bool baseLayerVisible READ baseLayerVisible NOTIFY layerStateChanged)
    Q_PROPERTY(bool overlayLayerVisible READ overlayLayerVisible NOTIFY layerStateChanged)
    Q_PROPERTY(int baseLayerOpacity READ baseLayerOpacity NOTIFY layerStateChanged)
    Q_PROPERTY(int overlayLayerOpacity READ overlayLayerOpacity NOTIFY layerStateChanged)
    Q_PROPERTY(bool showUvGuide READ showUvGuide NOTIFY layerStateChanged)
    Q_PROPERTY(bool isolateMode READ isolateMode NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool headVisible READ headVisible NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool torsoVisible READ torsoVisible NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool leftArmVisible READ leftArmVisible NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool rightArmVisible READ rightArmVisible NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool leftLegVisible READ leftLegVisible NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool rightLegVisible READ rightLegVisible NOTIFY partVisibilityChanged)
    Q_PROPERTY(bool hasSelection READ hasSelection NOTIFY selectionChanged)
    Q_PROPERTY(int selectionX READ selectionX NOTIFY selectionChanged)
    Q_PROPERTY(int selectionY READ selectionY NOTIFY selectionChanged)
    Q_PROPERTY(int selectionWidth READ selectionWidth NOTIFY selectionChanged)
    Q_PROPERTY(int selectionHeight READ selectionHeight NOTIFY selectionChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)
    Q_PROPERTY(QString lastInfo READ lastInfo NOTIFY lastInfoChanged)
    Q_PROPERTY(QString layerStateJson READ layerStateJson NOTIFY layerStateJsonChanged)

public:
    explicit EditorPresenter(QObject *parent = nullptr);

    [[nodiscard]] bool hasProject() const;
    [[nodiscard]] QString projectName() const;
    [[nodiscard]] QString projectPath() const;
    [[nodiscard]] QString projectFormat() const;
    [[nodiscard]] QString modelType() const;
    [[nodiscard]] QString textureDataUrl() const;
    [[nodiscard]] QString activeTool() const;
    [[nodiscard]] int brushSize() const;
    [[nodiscard]] int brushOpacity() const;
    [[nodiscard]] int brushRounding() const;
    [[nodiscard]] bool mirrorEnabled() const;
    [[nodiscard]] QString mirrorMode() const;
    [[nodiscard]] bool fillContiguous() const;
    [[nodiscard]] int tolerance() const;
    [[nodiscard]] QString activeLayer() const;
    [[nodiscard]] bool baseLayerVisible() const;
    [[nodiscard]] bool overlayLayerVisible() const;
    [[nodiscard]] int baseLayerOpacity() const;
    [[nodiscard]] int overlayLayerOpacity() const;
    [[nodiscard]] bool showUvGuide() const;
    [[nodiscard]] bool isolateMode() const;
    [[nodiscard]] bool headVisible() const;
    [[nodiscard]] bool torsoVisible() const;
    [[nodiscard]] bool leftArmVisible() const;
    [[nodiscard]] bool rightArmVisible() const;
    [[nodiscard]] bool leftLegVisible() const;
    [[nodiscard]] bool rightLegVisible() const;
    [[nodiscard]] bool hasSelection() const;
    [[nodiscard]] int selectionX() const;
    [[nodiscard]] int selectionY() const;
    [[nodiscard]] int selectionWidth() const;
    [[nodiscard]] int selectionHeight() const;
    [[nodiscard]] QString lastError() const;
    [[nodiscard]] QString lastInfo() const;
    [[nodiscard]] QString layerStateJson() const;

    Q_INVOKABLE void createBlankProject(const QString &name, int format, int model);
    Q_INVOKABLE bool openProject(const QString &directoryPath);
    Q_INVOKABLE bool importPng(const QString &path);
    Q_INVOKABLE bool importPngByNickname(const QString &nickname);
    Q_INVOKABLE bool saveProject(const QString &directoryPath = QString(),
                                 const QString &projectName = QString());
    Q_INVOKABLE bool exportPng(const QString &path);
    void applySkinLabDefaultTemplate();

    Q_INVOKABLE void setTool(const QString &tool);
    Q_INVOKABLE void setBrushSize(int size);
    Q_INVOKABLE void setBrushOpacity(int percent);
    Q_INVOKABLE void setBrushRounding(int percent);
    Q_INVOKABLE void setTolerance(int tolerance);
    Q_INVOKABLE void setMirrorEnabled(bool enabled);
    Q_INVOKABLE void setMirrorMode(const QString &mode);
    Q_INVOKABLE void setFillContiguous(bool enabled);
    Q_INVOKABLE void setActiveLayer(const QString &layer);
    Q_INVOKABLE void setActiveLayerId(const QString &layerId);
    Q_INVOKABLE void setBaseLayerVisible(bool visible);
    Q_INVOKABLE void setOverlayLayerVisible(bool visible);
    Q_INVOKABLE void setBaseLayerOpacity(int opacityPercent);
    Q_INVOKABLE void setOverlayLayerOpacity(int opacityPercent);
    Q_INVOKABLE void setLayerPresentation(bool baseVisible,
                                          bool overlayVisible,
                                          int baseOpacityPercent,
                                          int overlayOpacityPercent);
    Q_INVOKABLE void setShowUvGuide(bool visible);
    Q_INVOKABLE void setIsolateMode(bool enabled);
    Q_INVOKABLE void setIsolatedPart(const QString &part);
    Q_INVOKABLE void setPartVisible(const QString &part, bool visible);

    Q_INVOKABLE void paintPixel(int x, int y);
    Q_INVOKABLE void pickColor(int x, int y);
    Q_INVOKABLE void setColor(int r, int g, int b, int a = 255);
    Q_INVOKABLE void beginStroke(int x, int y);
    Q_INVOKABLE void continueStroke(int x, int y);
    Q_INVOKABLE void endStroke(int x, int y);

    Q_INVOKABLE void undo();
    Q_INVOKABLE void redo();

    Q_INVOKABLE bool hasAutosaveSnapshot() const;
    Q_INVOKABLE bool tryRecoverAutosave();
    Q_INVOKABLE void clearAutosaveSnapshot();
    Q_INVOKABLE void clearSelection();
    Q_INVOKABLE void setLayerStateJson(const QString &layerStateJson);
    void setProjectSetupMetadata(const QString &templateId, const QString &templateUsername);

signals:
    void projectChanged();
    void textureChanged();
    void toolChanged();
    void layerStateChanged();
    void partVisibilityChanged();
    void selectionChanged();
    void selectedColorChanged(int r, int g, int b, int a);
    void lastErrorChanged();
    void lastInfoChanged();
    void layerStateJsonChanged();

private:
    [[nodiscard]] ProjectLayer *activeProjectLayer();
    [[nodiscard]] const ProjectLayer *activeProjectLayer() const;
    [[nodiscard]] QImage compositedImageWithVisibility() const;
    [[nodiscard]] QVector<PixelDelta> computeDiff(const QImage &before, const QImage &after) const;
    void applyCommand(const EditCommand &command, bool useAfter);
    void applyAt(const PixelPoint &point);
    void recordCommand(const QString &layerId, const QImage &before, const QImage &after);
    void recordLayerStackCommand(const LayerStackState &before, const LayerStackState &after);
    void updateTextureDataUrl();
    bool isInsideTexture(const PixelPoint &point) const;
    void beginSelection(const PixelPoint &point);
    void updateSelection(const PixelPoint &point);
    void finishSelection(const PixelPoint &point);
    void beginMove(const PixelPoint &point);
    void updateMove(const PixelPoint &point);
    void finishMove(const PixelPoint &point);
    void applyMovePreview(const PixelPoint &point);
    bool selectionContains(const PixelPoint &point) const;
    void normalizeSelectionRect(int x1, int y1, int x2, int y2);
    bool applyImportedProject(const SkinProject &importedProject);
    void setError(const QString &message);
    void setInfo(const QString &message);
    [[nodiscard]] static SkinPart partFromString(const QString &part);
    [[nodiscard]] static QString partToString(SkinPart part);
    [[nodiscard]] bool isPointEditable(const PixelPoint &point) const;
    [[nodiscard]] bool isPointLayerVisible(const PixelPoint &point) const;
    [[nodiscard]] bool isPointPartVisible(const PixelPoint &point) const;
    [[nodiscard]] bool isPointInLayer(const PixelPoint &point, LayerType layer) const;
    [[nodiscard]] bool isPointInPart(const PixelPoint &point, SkinPart part) const;
    [[nodiscard]] PixelPoint mapLimbMirrorPoint(const PixelPoint &point) const;
    void syncLayerStateJsonFromLayers();

    ProjectSession m_session;
    ProjectRepository m_repository;
    PixelColor m_activeColor {255, 255, 255, 255};
    QString m_textureDataUrl;
    QString m_lastError;
    QString m_lastInfo;
    QTimer m_autosaveTimer;
    bool m_isSelecting {false};
    bool m_isMovingSelection {false};
    PixelPoint m_selectionAnchor {0, 0};
    PixelPoint m_moveAnchor {0, 0};
    SelectionState m_moveBaseSelection;
    QImage m_moveBeforeImage;
    int m_lastMoveTargetX {-1};
    int m_lastMoveTargetY {-1};
    bool m_hasProject {false};
};

}
