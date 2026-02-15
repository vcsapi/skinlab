#include "EditorPresenter.h"

#include "../domain/BrushOp.h"
#include "../domain/EraseOp.h"
#include "../domain/FillToolOp.h"
#include "../domain/MirrorMap.h"
#include "../domain/ReplaceColorOp.h"
#include "../editor/ToolState.h"
#include "../services/AutosaveService.h"
#include "../services/ExportService.h"
#include "../services/ImportService.h"

#include <QByteArray>
#include <QBuffer>
#include <QDir>
#include <QFileInfo>
#include <QRect>
#include <QVector>

namespace skinlab {

namespace {

struct UvRegion {
    int x;
    int y;
    int w;
    int h;
    LayerType layer;
    SkinPart part;
};

static bool containsPoint(const UvRegion &region, const PixelPoint &point)
{
    return point.x >= region.x
        && point.y >= region.y
        && point.x < (region.x + region.w)
        && point.y < (region.y + region.h);
}

static QVector<UvRegion> regionsForFormat(SkinFormat format)
{
    const QVector<UvRegion> common {
        {8, 0, 8, 8, LayerType::Base, SkinPart::Head},
        {16, 0, 8, 8, LayerType::Base, SkinPart::Head},
        {0, 8, 8, 8, LayerType::Base, SkinPart::Head},
        {8, 8, 8, 8, LayerType::Base, SkinPart::Head},
        {16, 8, 8, 8, LayerType::Base, SkinPart::Head},
        {24, 8, 8, 8, LayerType::Base, SkinPart::Head},
        {40, 0, 8, 8, LayerType::Overlay, SkinPart::Head},
        {48, 0, 8, 8, LayerType::Overlay, SkinPart::Head},
        {32, 8, 8, 8, LayerType::Overlay, SkinPart::Head},
        {40, 8, 8, 8, LayerType::Overlay, SkinPart::Head},
        {48, 8, 8, 8, LayerType::Overlay, SkinPart::Head},
        {56, 8, 8, 8, LayerType::Overlay, SkinPart::Head},

        {20, 16, 8, 4, LayerType::Base, SkinPart::Torso},
        {28, 16, 8, 4, LayerType::Base, SkinPart::Torso},
        {16, 20, 4, 12, LayerType::Base, SkinPart::Torso},
        {20, 20, 8, 12, LayerType::Base, SkinPart::Torso},
        {28, 20, 4, 12, LayerType::Base, SkinPart::Torso},
        {32, 20, 8, 12, LayerType::Base, SkinPart::Torso},

        {44, 16, 4, 4, LayerType::Base, SkinPart::RightArm},
        {48, 16, 4, 4, LayerType::Base, SkinPart::RightArm},
        {40, 20, 4, 12, LayerType::Base, SkinPart::RightArm},
        {44, 20, 4, 12, LayerType::Base, SkinPart::RightArm},
        {48, 20, 4, 12, LayerType::Base, SkinPart::RightArm},
        {52, 20, 4, 12, LayerType::Base, SkinPart::RightArm},

        {4, 16, 4, 4, LayerType::Base, SkinPart::RightLeg},
        {8, 16, 4, 4, LayerType::Base, SkinPart::RightLeg},
        {0, 20, 4, 12, LayerType::Base, SkinPart::RightLeg},
        {4, 20, 4, 12, LayerType::Base, SkinPart::RightLeg},
        {8, 20, 4, 12, LayerType::Base, SkinPart::RightLeg},
        {12, 20, 4, 12, LayerType::Base, SkinPart::RightLeg},
    };

    if (format == SkinFormat::Format64x32) {
        return common;
    }

    QVector<UvRegion> regions = common;
    const QVector<UvRegion> extended {
        {20, 32, 8, 4, LayerType::Overlay, SkinPart::Torso},
        {28, 32, 8, 4, LayerType::Overlay, SkinPart::Torso},
        {16, 36, 4, 12, LayerType::Overlay, SkinPart::Torso},
        {20, 36, 8, 12, LayerType::Overlay, SkinPart::Torso},
        {28, 36, 4, 12, LayerType::Overlay, SkinPart::Torso},
        {32, 36, 8, 12, LayerType::Overlay, SkinPart::Torso},

        {44, 32, 4, 4, LayerType::Overlay, SkinPart::RightArm},
        {48, 32, 4, 4, LayerType::Overlay, SkinPart::RightArm},
        {40, 36, 4, 12, LayerType::Overlay, SkinPart::RightArm},
        {44, 36, 4, 12, LayerType::Overlay, SkinPart::RightArm},
        {48, 36, 4, 12, LayerType::Overlay, SkinPart::RightArm},
        {52, 36, 4, 12, LayerType::Overlay, SkinPart::RightArm},

        {4, 32, 4, 4, LayerType::Overlay, SkinPart::RightLeg},
        {8, 32, 4, 4, LayerType::Overlay, SkinPart::RightLeg},
        {0, 36, 4, 12, LayerType::Overlay, SkinPart::RightLeg},
        {4, 36, 4, 12, LayerType::Overlay, SkinPart::RightLeg},
        {8, 36, 4, 12, LayerType::Overlay, SkinPart::RightLeg},
        {12, 36, 4, 12, LayerType::Overlay, SkinPart::RightLeg},

        {36, 48, 4, 4, LayerType::Base, SkinPart::LeftArm},
        {40, 48, 4, 4, LayerType::Base, SkinPart::LeftArm},
        {32, 52, 4, 12, LayerType::Base, SkinPart::LeftArm},
        {36, 52, 4, 12, LayerType::Base, SkinPart::LeftArm},
        {40, 52, 4, 12, LayerType::Base, SkinPart::LeftArm},
        {44, 52, 4, 12, LayerType::Base, SkinPart::LeftArm},

        {52, 48, 4, 4, LayerType::Overlay, SkinPart::LeftArm},
        {56, 48, 4, 4, LayerType::Overlay, SkinPart::LeftArm},
        {48, 52, 4, 12, LayerType::Overlay, SkinPart::LeftArm},
        {52, 52, 4, 12, LayerType::Overlay, SkinPart::LeftArm},
        {56, 52, 4, 12, LayerType::Overlay, SkinPart::LeftArm},
        {60, 52, 4, 12, LayerType::Overlay, SkinPart::LeftArm},

        {20, 48, 4, 4, LayerType::Base, SkinPart::LeftLeg},
        {24, 48, 4, 4, LayerType::Base, SkinPart::LeftLeg},
        {16, 52, 4, 12, LayerType::Base, SkinPart::LeftLeg},
        {20, 52, 4, 12, LayerType::Base, SkinPart::LeftLeg},
        {24, 52, 4, 12, LayerType::Base, SkinPart::LeftLeg},
        {28, 52, 4, 12, LayerType::Base, SkinPart::LeftLeg},

        {4, 48, 4, 4, LayerType::Overlay, SkinPart::LeftLeg},
        {8, 48, 4, 4, LayerType::Overlay, SkinPart::LeftLeg},
        {0, 52, 4, 12, LayerType::Overlay, SkinPart::LeftLeg},
        {4, 52, 4, 12, LayerType::Overlay, SkinPart::LeftLeg},
        {8, 52, 4, 12, LayerType::Overlay, SkinPart::LeftLeg},
        {12, 52, 4, 12, LayerType::Overlay, SkinPart::LeftLeg},
    };
    regions += extended;
    return regions;
}

}

EditorPresenter::EditorPresenter(QObject *parent)
    : QObject(parent)
{
    m_autosaveTimer.setInterval(30000);
    QObject::connect(&m_autosaveTimer, &QTimer::timeout, this, [this]() {
        if (m_hasProject) {
            AutosaveService::writeSnapshot(m_session.project);
        }
    });
}

bool EditorPresenter::hasProject() const
{
    return m_hasProject;
}

QString EditorPresenter::projectName() const
{
    return m_session.project.name;
}

QString EditorPresenter::projectPath() const
{
    return m_session.project.filePath;
}

QString EditorPresenter::projectFormat() const
{
    return skinFormatToString(m_session.project.format);
}

QString EditorPresenter::modelType() const
{
    return skinModelToString(m_session.project.model);
}

QString EditorPresenter::textureDataUrl() const
{
    return m_textureDataUrl;
}

QString EditorPresenter::activeTool() const
{
    return toolKindToString(m_session.editorState.tool.activeTool);
}

int EditorPresenter::brushSize() const
{
    return m_session.editorState.tool.brushSize;
}

bool EditorPresenter::mirrorEnabled() const
{
    return m_session.editorState.tool.mirrorEnabled;
}

QString EditorPresenter::mirrorMode() const
{
    return m_session.editorState.tool.mirrorLimbPairs ? QStringLiteral("LimbPairs") : QStringLiteral("Global");
}

bool EditorPresenter::fillContiguous() const
{
    return m_session.editorState.tool.fillContiguous;
}

int EditorPresenter::tolerance() const
{
    return m_session.editorState.tool.tolerance;
}

QString EditorPresenter::activeLayer() const
{
    return m_session.editorState.layer.activeLayer == LayerType::Base
        ? QStringLiteral("Base")
        : QStringLiteral("Overlay");
}

bool EditorPresenter::baseLayerVisible() const
{
    return m_session.editorState.layer.baseVisible;
}

bool EditorPresenter::overlayLayerVisible() const
{
    return m_session.editorState.layer.overlayVisible;
}

int EditorPresenter::baseLayerOpacity() const
{
    return m_session.editorState.layer.baseOpacityPercent;
}

int EditorPresenter::overlayLayerOpacity() const
{
    return m_session.editorState.layer.overlayOpacityPercent;
}

bool EditorPresenter::showUvGuide() const
{
    return m_session.editorState.showUvGuide;
}

bool EditorPresenter::isolateMode() const
{
    return m_session.editorState.partVisibility.isolateMode;
}

bool EditorPresenter::headVisible() const
{
    return m_session.editorState.partVisibility.visible.value(SkinPart::Head, true);
}

bool EditorPresenter::torsoVisible() const
{
    return m_session.editorState.partVisibility.visible.value(SkinPart::Torso, true);
}

bool EditorPresenter::leftArmVisible() const
{
    return m_session.editorState.partVisibility.visible.value(SkinPart::LeftArm, true);
}

bool EditorPresenter::rightArmVisible() const
{
    return m_session.editorState.partVisibility.visible.value(SkinPart::RightArm, true);
}

bool EditorPresenter::leftLegVisible() const
{
    return m_session.editorState.partVisibility.visible.value(SkinPart::LeftLeg, true);
}

bool EditorPresenter::rightLegVisible() const
{
    return m_session.editorState.partVisibility.visible.value(SkinPart::RightLeg, true);
}

bool EditorPresenter::hasSelection() const
{
    return m_session.editorState.selection.hasSelection;
}

int EditorPresenter::selectionX() const
{
    return m_session.editorState.selection.x;
}

int EditorPresenter::selectionY() const
{
    return m_session.editorState.selection.y;
}

int EditorPresenter::selectionWidth() const
{
    return m_session.editorState.selection.width;
}

int EditorPresenter::selectionHeight() const
{
    return m_session.editorState.selection.height;
}

QString EditorPresenter::lastError() const
{
    return m_lastError;
}

QString EditorPresenter::lastInfo() const
{
    return m_lastInfo;
}

QString EditorPresenter::layerStateJson() const
{
    return m_session.project.layerStateJson;
}

void EditorPresenter::createBlankProject(const QString &name, int format, int model)
{
    const auto fmt = format == 1 ? SkinFormat::Format64x32 : SkinFormat::Format64x64;
    const auto mdl = model == 1 ? SkinModelType::Alex : SkinModelType::Steve;

    m_session.project = SkinProject::createBlank(name.trimmed().isEmpty() ? QStringLiteral("My Skin") : name, fmt, mdl);
    m_session.history.clear();
    m_session.editorState = {};
    m_session.editorState.selection = {};
    m_isSelecting = false;
    m_isMovingSelection = false;
    m_hasProject = true;
    m_autosaveTimer.start();
    updateTextureDataUrl();
    emit projectChanged();
    emit layerStateJsonChanged();
    emit layerStateChanged();
    emit partVisibilityChanged();
    emit selectionChanged();
}

bool EditorPresenter::openProject(const QString &directoryPath)
{
    SkinProject loaded;
    const ValidationResult result = m_repository.load(directoryPath, loaded);
    if (!result.ok) {
        setError(result.errors.join("\n"));
        return false;
    }

    m_session.project = loaded;
    m_session.history.clear();
    m_session.editorState = {};
    m_session.editorState.selection = {};
    m_isSelecting = false;
    m_isMovingSelection = false;
    m_hasProject = true;
    m_autosaveTimer.start();
    updateTextureDataUrl();
    emit projectChanged();
    emit layerStateJsonChanged();
    emit layerStateChanged();
    emit partVisibilityChanged();
    emit selectionChanged();
    return true;
}

bool EditorPresenter::importPng(const QString &path)
{
    SkinProject imported;
    const ValidationResult result = ImportService::importPng(path, imported);
    if (!result.ok) {
        setError(result.errors.join("\n"));
        return false;
    }

    m_session.project = imported;
    m_session.history.clear();
    m_session.editorState = {};
    m_session.editorState.selection = {};
    m_isSelecting = false;
    m_isMovingSelection = false;
    m_hasProject = true;
    m_autosaveTimer.start();
    updateTextureDataUrl();
    emit projectChanged();
    emit layerStateJsonChanged();
    emit layerStateChanged();
    emit partVisibilityChanged();
    emit selectionChanged();
    return true;
}

bool EditorPresenter::saveProject(const QString &directoryPath, const QString &projectName)
{
    if (!m_hasProject) {
        return false;
    }

    const QString trimmedName = projectName.trimmed();
    if (!trimmedName.isEmpty()) {
        m_session.project.name = trimmedName;
    }

    QString target = directoryPath;
    if (target.isEmpty()) {
        target = m_session.project.filePath;
    }

    if (!directoryPath.isEmpty() && !trimmedName.isEmpty()) {
        QString safeName = trimmedName;
        safeName.replace('/', '_');
        safeName.replace('\\', '_');
        const QString currentDirName = QFileInfo(directoryPath).fileName();
        if (currentDirName != safeName) {
            target = QDir(directoryPath).filePath(safeName);
        }
    }

    if (target.isEmpty()) {
        setError(QStringLiteral("No project directory chosen."));
        return false;
    }

    m_session.project.updatedAt = QDateTime::currentDateTimeUtc();
    const ValidationResult result = m_repository.save(m_session.project, target);
    if (!result.ok) {
        setError(result.errors.join("\n"));
        return false;
    }

    setInfo(QStringLiteral("Project saved: %1").arg(QDir::toNativeSeparators(target)));
    emit projectChanged();
    emit layerStateJsonChanged();
    return true;
}

bool EditorPresenter::exportPng(const QString &path)
{
    if (!m_hasProject) {
        return false;
    }
    const ValidationResult result = ExportService::exportPng(m_session.project, path);
    if (!result.ok) {
        setError(result.errors.join("\n"));
        return false;
    }
    setInfo(QStringLiteral("Exported PNG: %1").arg(QDir::toNativeSeparators(path)));
    return true;
}

void EditorPresenter::setTool(const QString &tool)
{
    if (tool == "Brush") {
        m_session.editorState.tool.activeTool = ToolKind::Brush;
    } else if (tool == "Eraser") {
        m_session.editorState.tool.activeTool = ToolKind::Eraser;
    } else if (tool == "Fill") {
        m_session.editorState.tool.activeTool = ToolKind::Fill;
    } else if (tool == "Eyedropper") {
        m_session.editorState.tool.activeTool = ToolKind::Eyedropper;
    } else if (tool == "Replace") {
        m_session.editorState.tool.activeTool = ToolKind::ReplaceColor;
    } else if (tool == "Selection") {
        m_session.editorState.tool.activeTool = ToolKind::Selection;
    } else if (tool == "Move") {
        m_session.editorState.tool.activeTool = ToolKind::Move;
    }
    emit toolChanged();
}

void EditorPresenter::setBrushSize(int size)
{
    m_session.editorState.tool.brushSize = qMax(1, size);
    emit toolChanged();
}

void EditorPresenter::setTolerance(int tolerance)
{
    m_session.editorState.tool.tolerance = qBound(0, tolerance, 255);
    emit toolChanged();
}

void EditorPresenter::setMirrorEnabled(bool enabled)
{
    m_session.editorState.tool.mirrorEnabled = enabled;
    emit toolChanged();
}

void EditorPresenter::setMirrorMode(const QString &mode)
{
    m_session.editorState.tool.mirrorLimbPairs = (mode == QStringLiteral("LimbPairs"));
    emit toolChanged();
}

void EditorPresenter::setFillContiguous(bool enabled)
{
    m_session.editorState.tool.fillContiguous = enabled;
    emit toolChanged();
}

void EditorPresenter::setActiveLayer(const QString &layer)
{
    m_session.editorState.layer.activeLayer = (layer == QStringLiteral("Overlay")) ? LayerType::Overlay : LayerType::Base;
    emit layerStateChanged();
}

void EditorPresenter::setBaseLayerVisible(bool visible)
{
    if (m_session.editorState.layer.baseVisible == visible) {
        return;
    }
    m_session.editorState.layer.baseVisible = visible;
    updateTextureDataUrl();
    emit layerStateChanged();
}

void EditorPresenter::setOverlayLayerVisible(bool visible)
{
    if (m_session.editorState.layer.overlayVisible == visible) {
        return;
    }
    m_session.editorState.layer.overlayVisible = visible;
    updateTextureDataUrl();
    emit layerStateChanged();
}

void EditorPresenter::setBaseLayerOpacity(int opacityPercent)
{
    const int clamped = qBound(0, opacityPercent, 100);
    if (m_session.editorState.layer.baseOpacityPercent == clamped) {
        return;
    }
    m_session.editorState.layer.baseOpacityPercent = clamped;
    updateTextureDataUrl();
    emit layerStateChanged();
}

void EditorPresenter::setOverlayLayerOpacity(int opacityPercent)
{
    const int clamped = qBound(0, opacityPercent, 100);
    if (m_session.editorState.layer.overlayOpacityPercent == clamped) {
        return;
    }
    m_session.editorState.layer.overlayOpacityPercent = clamped;
    updateTextureDataUrl();
    emit layerStateChanged();
}

void EditorPresenter::setLayerPresentation(bool baseVisible,
                                           bool overlayVisible,
                                           int baseOpacityPercent,
                                           int overlayOpacityPercent)
{
    const int baseOpacity = qBound(0, baseOpacityPercent, 100);
    const int overlayOpacity = qBound(0, overlayOpacityPercent, 100);

    bool changed = false;
    if (m_session.editorState.layer.baseVisible != baseVisible) {
        m_session.editorState.layer.baseVisible = baseVisible;
        changed = true;
    }
    if (m_session.editorState.layer.overlayVisible != overlayVisible) {
        m_session.editorState.layer.overlayVisible = overlayVisible;
        changed = true;
    }
    if (m_session.editorState.layer.baseOpacityPercent != baseOpacity) {
        m_session.editorState.layer.baseOpacityPercent = baseOpacity;
        changed = true;
    }
    if (m_session.editorState.layer.overlayOpacityPercent != overlayOpacity) {
        m_session.editorState.layer.overlayOpacityPercent = overlayOpacity;
        changed = true;
    }

    if (!changed) {
        return;
    }

    updateTextureDataUrl();
    emit layerStateChanged();
}

void EditorPresenter::setShowUvGuide(bool visible)
{
    m_session.editorState.showUvGuide = visible;
    emit layerStateChanged();
}

void EditorPresenter::setIsolateMode(bool enabled)
{
    m_session.editorState.partVisibility.isolateMode = enabled;
    updateTextureDataUrl();
    emit partVisibilityChanged();
}

void EditorPresenter::setIsolatedPart(const QString &part)
{
    m_session.editorState.partVisibility.isolatedPart = partFromString(part);
    updateTextureDataUrl();
    emit partVisibilityChanged();
}

void EditorPresenter::setPartVisible(const QString &part, bool visible)
{
    m_session.editorState.partVisibility.visible[partFromString(part)] = visible;
    updateTextureDataUrl();
    emit partVisibilityChanged();
}

void EditorPresenter::paintPixel(int x, int y)
{
    if (!m_hasProject) {
        return;
    }
    if (x < 0 || y < 0 || x >= m_session.project.texture.width() || y >= m_session.project.texture.height()) {
        return;
    }
    applyAt({x, y});
}

void EditorPresenter::pickColor(int x, int y)
{
    if (!m_hasProject) {
        return;
    }
    m_activeColor = m_session.project.texture.pixel(x, y);
    emit selectedColorChanged(m_activeColor.r, m_activeColor.g, m_activeColor.b, m_activeColor.a);
}

void EditorPresenter::setColor(int r, int g, int b, int a)
{
    m_activeColor = {qBound(0, r, 255), qBound(0, g, 255), qBound(0, b, 255), qBound(0, a, 255)};
    emit selectedColorChanged(m_activeColor.r, m_activeColor.g, m_activeColor.b, m_activeColor.a);
}

void EditorPresenter::beginStroke(int x, int y)
{
    const PixelPoint point {x, y};
    if (!isInsideTexture(point)) {
        return;
    }

    switch (m_session.editorState.tool.activeTool) {
    case ToolKind::Brush:
    case ToolKind::Eraser:
    case ToolKind::Fill:
    case ToolKind::Eyedropper:
    case ToolKind::ReplaceColor:
        applyAt(point);
        break;
    case ToolKind::Selection:
        beginSelection(point);
        break;
    case ToolKind::Move:
        beginMove(point);
        break;
    }
}

void EditorPresenter::continueStroke(int x, int y)
{
    const PixelPoint point {x, y};
    if (!isInsideTexture(point)) {
        return;
    }

    switch (m_session.editorState.tool.activeTool) {
    case ToolKind::Brush:
    case ToolKind::Eraser:
        applyAt(point);
        break;
    case ToolKind::Selection:
        updateSelection(point);
        break;
    case ToolKind::Move:
        updateMove(point);
        break;
    case ToolKind::Fill:
    case ToolKind::Eyedropper:
    case ToolKind::ReplaceColor:
        break;
    }
}

void EditorPresenter::endStroke(int x, int y)
{
    const PixelPoint point {x, y};

    switch (m_session.editorState.tool.activeTool) {
    case ToolKind::Selection:
        finishSelection(point);
        break;
    case ToolKind::Move:
        finishMove(point);
        break;
    case ToolKind::Brush:
    case ToolKind::Eraser:
    case ToolKind::Fill:
    case ToolKind::Eyedropper:
    case ToolKind::ReplaceColor:
        break;
    }
}

void EditorPresenter::undo()
{
    if (!m_session.history.canUndo()) {
        return;
    }
    const EditCommand cmd = m_session.history.undo();
    m_session.project.texture = SkinTexture::fromImage(cmd.before());
    updateTextureDataUrl();
}

void EditorPresenter::redo()
{
    if (!m_session.history.canRedo()) {
        return;
    }
    const EditCommand cmd = m_session.history.redo();
    m_session.project.texture = SkinTexture::fromImage(cmd.after());
    updateTextureDataUrl();
}

bool EditorPresenter::hasAutosaveSnapshot() const
{
    return AutosaveService::hasSnapshot();
}

bool EditorPresenter::tryRecoverAutosave()
{
    if (!AutosaveService::hasSnapshot()) {
        return false;
    }

    SkinProject recovered;
    const ValidationResult result = AutosaveService::restoreSnapshot(recovered);
    if (!result.ok) {
        return false;
    }

    m_session.project = recovered;
    m_hasProject = true;
    m_session.history.clear();
    m_session.editorState = {};
    m_session.editorState.selection = {};
    m_isSelecting = false;
    m_isMovingSelection = false;
    m_autosaveTimer.start();
    updateTextureDataUrl();
    emit projectChanged();
    emit layerStateJsonChanged();
    emit layerStateChanged();
    emit partVisibilityChanged();
    emit selectionChanged();
    return true;
}

void EditorPresenter::clearAutosaveSnapshot()
{
    AutosaveService::clearSnapshot();
}

void EditorPresenter::setLayerStateJson(const QString &layerStateJson)
{
    if (m_session.project.layerStateJson == layerStateJson) {
        return;
    }
    m_session.project.layerStateJson = layerStateJson;
    emit layerStateJsonChanged();
}

void EditorPresenter::applyAt(const PixelPoint &point)
{
    if (!isPointEditable(point)) {
        return;
    }

    const QImage before = m_session.project.texture.toImage();

    switch (m_session.editorState.tool.activeTool) {
    case ToolKind::Brush:
        BrushOp::apply(m_session.project.texture, point, m_session.editorState.tool.brushSize, m_activeColor);
        break;
    case ToolKind::Eraser:
        EraseOp::apply(m_session.project.texture, point, m_session.editorState.tool.brushSize);
        break;
    case ToolKind::Fill:
        if (m_session.editorState.tool.fillContiguous) {
            FillToolOp::applyContiguous(m_session.project.texture, point, m_activeColor);
        } else {
            FillToolOp::applyReplaceAll(m_session.project.texture,
                                        m_session.project.texture.pixel(point.x, point.y),
                                        m_activeColor);
        }
        break;
    case ToolKind::Eyedropper:
        pickColor(point.x, point.y);
        break;
    case ToolKind::ReplaceColor:
        ReplaceColorOp::apply(m_session.project.texture,
                              m_session.project.texture.pixel(point.x, point.y),
                              m_activeColor,
                              m_session.editorState.tool.tolerance);
        break;
    case ToolKind::Selection:
    case ToolKind::Move:
        break;
    }

    if (m_session.editorState.tool.mirrorEnabled
        && m_session.editorState.tool.activeTool != ToolKind::Eyedropper) {
        const PixelPoint mirrored = m_session.editorState.tool.mirrorLimbPairs
            ? mapLimbMirrorPoint(point)
            : MirrorMap::horizontal(m_session.project.texture.width(), point);
        if (isPointEditable(mirrored)) {
            if (m_session.editorState.tool.activeTool == ToolKind::Brush) {
                BrushOp::apply(m_session.project.texture, mirrored, m_session.editorState.tool.brushSize, m_activeColor);
            } else if (m_session.editorState.tool.activeTool == ToolKind::Eraser) {
                EraseOp::apply(m_session.project.texture, mirrored, m_session.editorState.tool.brushSize);
            }
        }
    }

    const QImage after = m_session.project.texture.toImage();
    if (before != after) {
        recordCommand(before, after);
        updateTextureDataUrl();
    }
}

void EditorPresenter::recordCommand(const QImage &before, const QImage &after)
{
    m_session.history.push(EditCommand(before, after));
}

bool EditorPresenter::isInsideTexture(const PixelPoint &point) const
{
    if (!m_hasProject) {
        return false;
    }
    return point.x >= 0
        && point.y >= 0
        && point.x < m_session.project.texture.width()
        && point.y < m_session.project.texture.height();
}

void EditorPresenter::beginSelection(const PixelPoint &point)
{
    m_isSelecting = true;
    m_selectionAnchor = point;
    normalizeSelectionRect(point.x, point.y, point.x, point.y);
    emit selectionChanged();
}

void EditorPresenter::updateSelection(const PixelPoint &point)
{
    if (!m_isSelecting) {
        return;
    }
    normalizeSelectionRect(m_selectionAnchor.x, m_selectionAnchor.y, point.x, point.y);
    emit selectionChanged();
}

void EditorPresenter::finishSelection(const PixelPoint &point)
{
    if (!m_isSelecting) {
        return;
    }
    m_isSelecting = false;
    normalizeSelectionRect(m_selectionAnchor.x, m_selectionAnchor.y, point.x, point.y);
    emit selectionChanged();
}

void EditorPresenter::beginMove(const PixelPoint &point)
{
    if (!m_session.editorState.selection.hasSelection || !selectionContains(point)) {
        m_isMovingSelection = false;
        return;
    }
    m_isMovingSelection = true;
    m_moveAnchor = point;
    m_moveBaseSelection = m_session.editorState.selection;
    m_moveBeforeImage = m_session.project.texture.toImage();
}

void EditorPresenter::updateMove(const PixelPoint &point)
{
    if (!m_isMovingSelection) {
        return;
    }
    applyMovePreview(point);
}

void EditorPresenter::finishMove(const PixelPoint &point)
{
    if (!m_isMovingSelection) {
        return;
    }

    applyMovePreview(point);
    m_isMovingSelection = false;

    const QImage after = m_session.project.texture.toImage();
    if (!m_moveBeforeImage.isNull() && after != m_moveBeforeImage) {
        recordCommand(m_moveBeforeImage, after);
    }
}

void EditorPresenter::applyMovePreview(const PixelPoint &point)
{
    if (m_moveBeforeImage.isNull()) {
        return;
    }

    const int texWidth = m_moveBeforeImage.width();
    const int texHeight = m_moveBeforeImage.height();
    const QRect baseRect(m_moveBaseSelection.x,
                         m_moveBaseSelection.y,
                         m_moveBaseSelection.width,
                         m_moveBaseSelection.height);
    if (!baseRect.isValid()) {
        return;
    }

    const int deltaX = point.x - m_moveAnchor.x;
    const int deltaY = point.y - m_moveAnchor.y;
    const int maxX = qMax(0, texWidth - baseRect.width());
    const int maxY = qMax(0, texHeight - baseRect.height());
    const int targetX = qBound(0, m_moveBaseSelection.x + deltaX, maxX);
    const int targetY = qBound(0, m_moveBaseSelection.y + deltaY, maxY);

    QImage nextImage = m_moveBeforeImage;
    const QImage selectedPixels = m_moveBeforeImage.copy(baseRect);

    for (int y = baseRect.top(); y <= baseRect.bottom(); ++y) {
        for (int x = baseRect.left(); x <= baseRect.right(); ++x) {
            nextImage.setPixelColor(x, y, QColor(0, 0, 0, 0));
        }
    }

    for (int y = 0; y < selectedPixels.height(); ++y) {
        for (int x = 0; x < selectedPixels.width(); ++x) {
            nextImage.setPixelColor(targetX + x, targetY + y, selectedPixels.pixelColor(x, y));
        }
    }

    m_session.project.texture = SkinTexture::fromImage(nextImage);
    m_session.editorState.selection.hasSelection = true;
    m_session.editorState.selection.x = targetX;
    m_session.editorState.selection.y = targetY;
    m_session.editorState.selection.width = baseRect.width();
    m_session.editorState.selection.height = baseRect.height();
    emit selectionChanged();
    updateTextureDataUrl();
}

bool EditorPresenter::selectionContains(const PixelPoint &point) const
{
    if (!m_session.editorState.selection.hasSelection) {
        return false;
    }
    return point.x >= m_session.editorState.selection.x
        && point.y >= m_session.editorState.selection.y
        && point.x < (m_session.editorState.selection.x + m_session.editorState.selection.width)
        && point.y < (m_session.editorState.selection.y + m_session.editorState.selection.height);
}

void EditorPresenter::normalizeSelectionRect(int x1, int y1, int x2, int y2)
{
    const int left = qMin(x1, x2);
    const int top = qMin(y1, y2);
    const int right = qMax(x1, x2);
    const int bottom = qMax(y1, y2);

    m_session.editorState.selection.hasSelection = true;
    m_session.editorState.selection.x = left;
    m_session.editorState.selection.y = top;
    m_session.editorState.selection.width = right - left + 1;
    m_session.editorState.selection.height = bottom - top + 1;
}

void EditorPresenter::updateTextureDataUrl()
{
    QImage preview = m_session.project.texture.toImage();
    const int baseOpacity = qBound(0, m_session.editorState.layer.baseOpacityPercent, 100);
    const int overlayOpacity = qBound(0, m_session.editorState.layer.overlayOpacityPercent, 100);

    for (int y = 0; y < preview.height(); ++y) {
        for (int x = 0; x < preview.width(); ++x) {
            const PixelPoint point {x, y};
            if (!isPointLayerVisible(point) || !isPointPartVisible(point)) {
                preview.setPixelColor(x, y, QColor(0, 0, 0, 0));
                continue;
            }

            const bool inBase = isPointInLayer(point, LayerType::Base);
            const bool inOverlay = isPointInLayer(point, LayerType::Overlay);
            int opacityPercent = 100;
            if (inOverlay && !inBase) {
                opacityPercent = overlayOpacity;
            } else if (inBase && !inOverlay) {
                opacityPercent = baseOpacity;
            } else if (inBase && inOverlay) {
                opacityPercent = qMin(baseOpacity, overlayOpacity);
            }

            if (opacityPercent < 100) {
                QColor c = preview.pixelColor(x, y);
                c.setAlpha((c.alpha() * opacityPercent) / 100);
                preview.setPixelColor(x, y, c);
            }
        }
    }

    QByteArray rawBytes;
    QBuffer buffer(&rawBytes);
    buffer.open(QIODevice::WriteOnly);
    preview.save(&buffer, "PNG");
    const QByteArray pngBytes = rawBytes.toBase64();
    m_textureDataUrl = QStringLiteral("data:image/png;base64,") + QString::fromLatin1(pngBytes);
    emit textureChanged();
}

void EditorPresenter::setError(const QString &message)
{
    m_lastError = message;
    emit lastErrorChanged();
}

void EditorPresenter::setInfo(const QString &message)
{
    m_lastInfo = message;
    emit lastInfoChanged();
}

SkinPart EditorPresenter::partFromString(const QString &part)
{
    if (part == QStringLiteral("Torso")) {
        return SkinPart::Torso;
    }
    if (part == QStringLiteral("LeftArm")) {
        return SkinPart::LeftArm;
    }
    if (part == QStringLiteral("RightArm")) {
        return SkinPart::RightArm;
    }
    if (part == QStringLiteral("LeftLeg")) {
        return SkinPart::LeftLeg;
    }
    if (part == QStringLiteral("RightLeg")) {
        return SkinPart::RightLeg;
    }
    return SkinPart::Head;
}

QString EditorPresenter::partToString(SkinPart part)
{
    switch (part) {
    case SkinPart::Head:
        return QStringLiteral("Head");
    case SkinPart::Torso:
        return QStringLiteral("Torso");
    case SkinPart::LeftArm:
        return QStringLiteral("LeftArm");
    case SkinPart::RightArm:
        return QStringLiteral("RightArm");
    case SkinPart::LeftLeg:
        return QStringLiteral("LeftLeg");
    case SkinPart::RightLeg:
        return QStringLiteral("RightLeg");
    }
    return QStringLiteral("Head");
}

bool EditorPresenter::isPointEditable(const PixelPoint &point) const
{
    if (!isPointInLayer(point, m_session.editorState.layer.activeLayer)) {
        return false;
    }

    if (m_session.editorState.layer.activeLayer == LayerType::Base && !m_session.editorState.layer.baseVisible) {
        return false;
    }
    if (m_session.editorState.layer.activeLayer == LayerType::Overlay && !m_session.editorState.layer.overlayVisible) {
        return false;
    }

    return isPointPartVisible(point);
}

bool EditorPresenter::isPointLayerVisible(const PixelPoint &point) const
{
    const bool inBase = isPointInLayer(point, LayerType::Base);
    const bool inOverlay = isPointInLayer(point, LayerType::Overlay);

    if (!inBase && !inOverlay) {
        return true;
    }

    bool visible = false;
    if (inBase) {
        visible = visible || m_session.editorState.layer.baseVisible;
    }
    if (inOverlay) {
        visible = visible || m_session.editorState.layer.overlayVisible;
    }
    return visible;
}

bool EditorPresenter::isPointPartVisible(const PixelPoint &point) const
{
    const QVector<UvRegion> regions = regionsForFormat(m_session.project.format);
    bool matchedAnyRegion = false;
    for (const UvRegion &region : regions) {
        if (!containsPoint(region, point)) {
            continue;
        }
        matchedAnyRegion = true;
        if (m_session.editorState.partVisibility.isolateMode) {
            if (region.part == m_session.editorState.partVisibility.isolatedPart) {
                return true;
            }
            continue;
        }

        if (m_session.editorState.partVisibility.visible.value(region.part, true)) {
            return true;
        }
    }

    return !matchedAnyRegion;
}

bool EditorPresenter::isPointInLayer(const PixelPoint &point, LayerType layer) const
{
    const QVector<UvRegion> regions = regionsForFormat(m_session.project.format);
    for (const UvRegion &region : regions) {
        if (region.layer == layer && containsPoint(region, point)) {
            return true;
        }
    }
    return false;
}

bool EditorPresenter::isPointInPart(const PixelPoint &point, SkinPart part) const
{
    const QVector<UvRegion> regions = regionsForFormat(m_session.project.format);
    for (const UvRegion &region : regions) {
        if (region.part == part && containsPoint(region, point)) {
            return true;
        }
    }
    return false;
}

PixelPoint EditorPresenter::mapLimbMirrorPoint(const PixelPoint &point) const
{
    struct MirrorRegion {
        QRect from;
        QRect to;
        bool flipX;
    };

    QVector<MirrorRegion> maps;
    maps.reserve(80);

    const auto addPair = [&maps](const QRect &a, const QRect &b) {
        maps.push_back({a, b, true});
        maps.push_back({b, a, true});
    };
    const auto addSelf = [&maps](const QRect &a) {
        maps.push_back({a, a, true});
    };

    // Head (base)
    addSelf(QRect(8, 0, 8, 8));    // top
    addSelf(QRect(16, 0, 8, 8));   // bottom
    addPair(QRect(0, 8, 8, 8), QRect(16, 8, 8, 8)); // left <-> right
    addSelf(QRect(8, 8, 8, 8));    // front
    addSelf(QRect(24, 8, 8, 8));   // back

    // Head (overlay)
    addSelf(QRect(40, 0, 8, 8));
    addSelf(QRect(48, 0, 8, 8));
    addPair(QRect(32, 8, 8, 8), QRect(48, 8, 8, 8));
    addSelf(QRect(40, 8, 8, 8));
    addSelf(QRect(56, 8, 8, 8));

    // Torso (base)
    addSelf(QRect(20, 16, 8, 4));  // top
    addSelf(QRect(28, 16, 8, 4));  // bottom
    addPair(QRect(16, 20, 4, 12), QRect(28, 20, 4, 12)); // left <-> right
    addSelf(QRect(20, 20, 8, 12)); // front
    addSelf(QRect(32, 20, 8, 12)); // back

    // Torso (overlay)
    if (m_session.project.format == SkinFormat::Format64x64) {
        addSelf(QRect(20, 32, 8, 4));
        addSelf(QRect(28, 32, 8, 4));
        addPair(QRect(16, 36, 4, 12), QRect(28, 36, 4, 12));
        addSelf(QRect(20, 36, 8, 12));
        addSelf(QRect(32, 36, 8, 12));
    }

    if (m_session.project.format == SkinFormat::Format64x64) {
        // Right arm (base) <-> Left arm (base)
        addPair(QRect(44, 16, 4, 4), QRect(36, 48, 4, 4));   // top
        addPair(QRect(48, 16, 4, 4), QRect(40, 48, 4, 4));   // bottom
        addPair(QRect(44, 20, 4, 12), QRect(36, 52, 4, 12)); // front
        addPair(QRect(52, 20, 4, 12), QRect(44, 52, 4, 12)); // back
        addPair(QRect(40, 20, 4, 12), QRect(40, 52, 4, 12)); // inner
        addPair(QRect(48, 20, 4, 12), QRect(32, 52, 4, 12)); // outer

        // Right arm (overlay) <-> Left arm (overlay)
        addPair(QRect(44, 32, 4, 4), QRect(52, 48, 4, 4));
        addPair(QRect(48, 32, 4, 4), QRect(56, 48, 4, 4));
        addPair(QRect(44, 36, 4, 12), QRect(52, 52, 4, 12));
        addPair(QRect(52, 36, 4, 12), QRect(60, 52, 4, 12));
        addPair(QRect(40, 36, 4, 12), QRect(56, 52, 4, 12));
        addPair(QRect(48, 36, 4, 12), QRect(48, 52, 4, 12));

        // Right leg (base) <-> Left leg (base)
        addPair(QRect(4, 16, 4, 4), QRect(20, 48, 4, 4));    // top
        addPair(QRect(8, 16, 4, 4), QRect(24, 48, 4, 4));    // bottom
        addPair(QRect(4, 20, 4, 12), QRect(20, 52, 4, 12));  // front
        addPair(QRect(12, 20, 4, 12), QRect(28, 52, 4, 12)); // back
        addPair(QRect(0, 20, 4, 12), QRect(24, 52, 4, 12));  // inner
        addPair(QRect(8, 20, 4, 12), QRect(16, 52, 4, 12));  // outer

        // Right leg (overlay) <-> Left leg (overlay)
        addPair(QRect(4, 32, 4, 4), QRect(4, 48, 4, 4));
        addPair(QRect(8, 32, 4, 4), QRect(8, 48, 4, 4));
        addPair(QRect(4, 36, 4, 12), QRect(4, 52, 4, 12));
        addPair(QRect(12, 36, 4, 12), QRect(12, 52, 4, 12));
        addPair(QRect(0, 36, 4, 12), QRect(8, 52, 4, 12));
        addPair(QRect(8, 36, 4, 12), QRect(0, 52, 4, 12));
    } else {
        // Legacy 64x32: mirror right arm/leg to themselves.
        addSelf(QRect(44, 16, 4, 4));
        addSelf(QRect(48, 16, 4, 4));
        addSelf(QRect(44, 20, 4, 12));
        addSelf(QRect(52, 20, 4, 12));
        addPair(QRect(40, 20, 4, 12), QRect(48, 20, 4, 12));

        addSelf(QRect(4, 16, 4, 4));
        addSelf(QRect(8, 16, 4, 4));
        addSelf(QRect(4, 20, 4, 12));
        addSelf(QRect(12, 20, 4, 12));
        addPair(QRect(0, 20, 4, 12), QRect(8, 20, 4, 12));
    }

    for (const MirrorRegion &map : maps) {
        if (!map.from.contains(point.x, point.y)) {
            continue;
        }
        const int localX = point.x - map.from.x();
        const int localY = point.y - map.from.y();
        const int mappedX = map.flipX ? (map.to.x() + map.to.width() - 1 - localX)
                                      : (map.to.x() + localX);
        return {mappedX, map.to.y() + localY};
    }

    return MirrorMap::horizontal(m_session.project.texture.width(), point);
}

}
