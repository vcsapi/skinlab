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
#include "../services/NicknameImportService.h"

#include <QByteArray>
#include <QBuffer>
#include <QDir>
#include <QFileInfo>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPainter>
#include <QRect>
#include <QSet>
#include <QUuid>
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

static QVector<UvRegion> regionsForFormat(SkinFormat format);

static bool containsPoint(const UvRegion &region, const PixelPoint &point)
{
    return point.x >= region.x
        && point.y >= region.y
        && point.x < (region.x + region.w)
        && point.y < (region.y + region.h);
}

static bool findSurfaceRegionForPoint(SkinFormat format, const PixelPoint &point, UvRegion &regionOut)
{
    const QVector<UvRegion> regions = regionsForFormat(format);
    for (const UvRegion &region : regions) {
        if (!containsPoint(region, point)) {
            continue;
        }
        regionOut = region;
        return true;
    }
    return false;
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

static QString layerStateJsonFromLayers(const QVector<ProjectLayer> &layers)
{
    QJsonArray items;
    for (const ProjectLayer &layer : layers) {
        QJsonObject item;
        const bool forceUnlockedCoreLayer = (layer.kind == QStringLiteral("Base") || layer.kind == QStringLiteral("Overlay"));
        item["layerId"] = layer.id;
        item["label"] = layer.name;
        item["isVisible"] = layer.visible;
        item["opacityPercent"] = qBound(0, layer.opacityPercent, 100);
        item["layerKind"] = layer.kind;
        item["locked"] = forceUnlockedCoreLayer ? false : layer.locked;
        item["duplicateOfLayerId"] = QString();
        items.push_back(item);
    }
    return QString::fromUtf8(QJsonDocument(items).toJson(QJsonDocument::Compact));
}

static bool areLayerStacksEqual(const LayerStackState &a, const LayerStackState &b)
{
    if (a.selectedLayerId != b.selectedLayerId) {
        return false;
    }
    if (a.layers.size() != b.layers.size()) {
        return false;
    }
    for (int i = 0; i < a.layers.size(); ++i) {
        const ProjectLayer &left = a.layers.at(i);
        const ProjectLayer &right = b.layers.at(i);
        if (left.id != right.id
            || left.name != right.name
            || left.kind != right.kind
            || left.visible != right.visible
            || left.opacityPercent != right.opacityPercent
            || left.locked != right.locked
            || left.texture.toImage() != right.texture.toImage()) {
            return false;
        }
    }
    return true;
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

int EditorPresenter::brushOpacity() const
{
    return m_session.editorState.tool.brushOpacityPercent;
}

int EditorPresenter::brushRounding() const
{
    return m_session.editorState.tool.brushRoundingPercent;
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
    const ProjectLayer *layer = activeProjectLayer();
    if (layer != nullptr && layer->kind == QStringLiteral("Overlay")) {
        return QStringLiteral("Overlay");
    }
    return QStringLiteral("Base");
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
    m_session.project.ensureLayerStack();
    syncLayerStateJsonFromLayers();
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
    m_session.project.ensureLayerStack();
    syncLayerStateJsonFromLayers();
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
    return applyImportedProject(imported);
}

bool EditorPresenter::importPngByNickname(const QString &nickname)
{
    const NicknameImportResult remoteImport = NicknameImportService::importByNickname(nickname);
    if (!remoteImport.ok) {
        setError(remoteImport.error);
        return false;
    }

    SkinProject imported;
    const ValidationResult result = ImportService::importImage(remoteImport.image, remoteImport.resolvedName, imported);
    if (!result.ok) {
        setError(result.errors.join("\n"));
        return false;
    }

    return applyImportedProject(imported);
}

bool EditorPresenter::applyImportedProject(const SkinProject &importedProject)
{
    SkinProject imported = importedProject;
    const QString importedBaseId = imported.firstLayerIdByKind(QStringLiteral("Base"));
    const QString importedOverlayId = imported.firstLayerIdByKind(QStringLiteral("Overlay"));
    const ProjectLayer *importedBase = imported.findLayer(importedBaseId);
    const ProjectLayer *importedOverlay = imported.findLayer(importedOverlayId);
    const bool canReplaceInPlace = m_hasProject
        && m_session.project.textureWidth() == imported.textureWidth()
        && m_session.project.textureHeight() == imported.textureHeight()
        && importedBase != nullptr
        && importedOverlay != nullptr;

    if (canReplaceInPlace) {
        m_session.project.ensureLayerStack();
        m_session.project.format = imported.format;
        m_session.project.model = imported.model;

        ProjectLayer *baseLayer = m_session.project.findLayer(m_session.project.firstLayerIdByKind(QStringLiteral("Base")));
        if (baseLayer == nullptr) {
            ProjectLayer created;
            created.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
            created.name = QStringLiteral("Base");
            created.kind = QStringLiteral("Base");
            created.visible = true;
            created.opacityPercent = 100;
            created.locked = false;
            created.texture = SkinTexture(m_session.project.textureWidth(), m_session.project.textureHeight());
            m_session.project.layers.push_back(created);
            baseLayer = &m_session.project.layers.last();
        }

        ProjectLayer *overlayLayer = m_session.project.findLayer(m_session.project.firstLayerIdByKind(QStringLiteral("Overlay")));
        if (overlayLayer == nullptr) {
            ProjectLayer created;
            created.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
            created.name = QStringLiteral("Overlay");
            created.kind = QStringLiteral("Overlay");
            created.visible = true;
            created.opacityPercent = 100;
            created.locked = false;
            created.texture = SkinTexture(m_session.project.textureWidth(), m_session.project.textureHeight());
            m_session.project.layers.push_back(created);
            overlayLayer = &m_session.project.layers.last();
        }

        baseLayer->kind = QStringLiteral("Base");
        overlayLayer->kind = QStringLiteral("Overlay");
        baseLayer->texture = importedBase->texture;
        overlayLayer->texture = importedOverlay->texture;
        m_session.project.selectedLayerId = baseLayer->id;
        m_session.project.texture = SkinTexture::fromImage(m_session.project.compositedImage());
    } else {
        m_session.project = imported;
        m_session.project.ensureLayerStack();
        const QString baseLayerId = m_session.project.firstLayerIdByKind(QStringLiteral("Base"));
        if (!baseLayerId.isEmpty()) {
            m_session.project.selectedLayerId = baseLayerId;
        }
    }

    syncLayerStateJsonFromLayers();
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

void EditorPresenter::applySkinLabDefaultTemplate()
{
    if (!m_hasProject) {
        return;
    }

    QImage source(QStringLiteral(":/qt/qml/SkinLab/assets/uv/def.png"));
    if (source.isNull()) {
        source = QImage(QStringLiteral("assets/uv/def.png"));
    }
    if (source.isNull()) {
        setError(QStringLiteral("Failed to load SkinLab default template."));
        return;
    }

    QImage templateImage = source.convertToFormat(QImage::Format_RGBA8888);
    if (templateImage.width() != m_session.project.textureWidth()
        || templateImage.height() != m_session.project.textureHeight()) {
        templateImage = templateImage.scaled(m_session.project.textureWidth(),
                                             m_session.project.textureHeight(),
                                             Qt::IgnoreAspectRatio,
                                             Qt::FastTransformation);
    }

    SkinProject imported;
    const ValidationResult result = ImportService::importImage(templateImage,
                                                               m_session.project.name,
                                                               imported);
    if (!result.ok) {
        setError(result.errors.join("\n"));
        return;
    }

    imported.format = m_session.project.format;
    imported.model = m_session.project.model;
    imported.name = m_session.project.name;
    imported.filePath = m_session.project.filePath;

    applyImportedProject(imported);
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
    m_session.editorState.tool.brushSize = qBound(1, size, 256);
    emit toolChanged();
}

void EditorPresenter::setBrushOpacity(int percent)
{
    m_session.editorState.tool.brushOpacityPercent = qBound(0, percent, 100);
    emit toolChanged();
}

void EditorPresenter::setBrushRounding(int percent)
{
    m_session.editorState.tool.brushRoundingPercent = qBound(0, percent, 100);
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
    const QString wantedKind = (m_session.editorState.layer.activeLayer == LayerType::Overlay)
        ? QStringLiteral("Overlay")
        : QStringLiteral("Base");
    const QString byKind = m_session.project.firstLayerIdByKind(wantedKind);
    if (!byKind.isEmpty()) {
        m_session.project.selectedLayerId = byKind;
    }
    emit layerStateChanged();
}

void EditorPresenter::setActiveLayerId(const QString &layerId)
{
    if (layerId.isEmpty()) {
        return;
    }
    ProjectLayer *layer = m_session.project.findLayer(layerId);
    if (layer == nullptr) {
        return;
    }
    m_session.project.selectedLayerId = layerId;
    m_session.editorState.layer.activeLayer = (layer->kind == QStringLiteral("Overlay"))
        ? LayerType::Overlay
        : LayerType::Base;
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
    if (x < 0 || y < 0 || x >= m_session.project.textureWidth() || y >= m_session.project.textureHeight()) {
        return;
    }
    applyAt({x, y});
}

void EditorPresenter::pickColor(int x, int y)
{
    if (!m_hasProject) {
        return;
    }
    const QImage composited = m_session.project.compositedImage();
    if (x < 0 || y < 0 || x >= composited.width() || y >= composited.height()) {
        return;
    }
    m_activeColor = PixelColor::fromQColor(composited.pixelColor(x, y));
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
    applyCommand(cmd, false);
    updateTextureDataUrl();
    if (cmd.isLayerStackCommand()) {
        emit layerStateJsonChanged();
        emit layerStateChanged();
    }
}

void EditorPresenter::redo()
{
    if (!m_session.history.canRedo()) {
        return;
    }
    const EditCommand cmd = m_session.history.redo();
    applyCommand(cmd, true);
    updateTextureDataUrl();
    if (cmd.isLayerStackCommand()) {
        emit layerStateJsonChanged();
        emit layerStateChanged();
    }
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
    m_session.project.ensureLayerStack();
    syncLayerStateJsonFromLayers();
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

void EditorPresenter::clearSelection()
{
    m_session.editorState.selection = {};
    m_isSelecting = false;
    m_isMovingSelection = false;
    emit selectionChanged();
}

void EditorPresenter::setLayerStateJson(const QString &layerStateJson)
{
    if (m_session.project.layerStateJson == layerStateJson) {
        return;
    }
    const LayerStackState beforeState {
        m_session.project.layers,
        m_session.project.selectedLayerId,
        m_session.project.layerStateJson
    };
    m_session.project.layerStateJson = layerStateJson;

    const QJsonDocument doc = QJsonDocument::fromJson(layerStateJson.toUtf8());
    if (doc.isArray()) {
        const QVector<ProjectLayer> existingLayers = m_session.project.layers;
        QVector<bool> existingUsed(existingLayers.size(), false);
        QSet<QString> reservedIds;

        const auto matchExistingIndexById = [&](const QString &id) -> int {
            if (id.isEmpty()) {
                return -1;
            }
            for (int i = 0; i < existingLayers.size(); ++i) {
                if (!existingUsed[i] && existingLayers.at(i).id == id) {
                    return i;
                }
            }
            return -1;
        };
        const auto matchLegacyLockedKindIndex = [&](const QString &id, const QString &kind) -> int {
            if (!((id == QStringLiteral("base") && kind == QStringLiteral("Base"))
                  || (id == QStringLiteral("overlay") && kind == QStringLiteral("Overlay")))) {
                return -1;
            }
            for (int i = 0; i < existingLayers.size(); ++i) {
                const ProjectLayer &candidate = existingLayers.at(i);
                if (!existingUsed[i]
                    && candidate.kind == kind) {
                    return i;
                }
            }
            return -1;
        };
        const auto matchExistingIndexByKind = [&](const QString &kind) -> int {
            if (kind != QStringLiteral("Base") && kind != QStringLiteral("Overlay")) {
                return -1;
            }
            for (int i = 0; i < existingLayers.size(); ++i) {
                const ProjectLayer &candidate = existingLayers.at(i);
                if (!existingUsed[i]
                    && candidate.kind == kind) {
                    return i;
                }
            }
            return -1;
        };
        const auto matchExistingIndexByPosition = [&](int idx) -> int {
            if (idx < 0 || idx >= existingLayers.size() || existingUsed[idx]) {
                return -1;
            }
            return idx;
        };
        const auto findAnyById = [&](const QString &id) -> ProjectLayer {
            if (id.isEmpty()) {
                return {};
            }
            for (const ProjectLayer &candidate : existingLayers) {
                if (candidate.id == id) {
                    return candidate;
                }
            }
            return {};
        };

        QVector<ProjectLayer> rebuilt;
        const QJsonArray arr = doc.array();
        rebuilt.reserve(arr.size());
        int logicalIndex = 0;
        for (const QJsonValue &value : arr) {
            if (!value.isObject()) {
                continue;
            }
            const QJsonObject obj = value.toObject();
            QString requestedId = obj.value("layerId").toString();
            if (requestedId.isEmpty()) {
                requestedId = obj.value("id").toString();
            }
            QString kind = obj.value("layerKind").toString("Both");
            if (kind != QStringLiteral("Base") && kind != QStringLiteral("Overlay") && kind != QStringLiteral("Both")) {
                kind = QStringLiteral("Both");
            }

            int matchedIndex = matchExistingIndexById(requestedId);
            const bool hasExplicitRequestedId = !requestedId.isEmpty();
            if (matchedIndex < 0) {
                matchedIndex = matchLegacyLockedKindIndex(requestedId, kind);
            }
            if (matchedIndex < 0) {
                matchedIndex = matchExistingIndexByKind(kind);
            }
            // Position fallback is only for legacy rows that don't carry ids.
            // With explicit ids, fallback-by-index can leak deleted layer textures.
            if (matchedIndex < 0 && !hasExplicitRequestedId) {
                matchedIndex = matchExistingIndexByPosition(logicalIndex);
            }

            ProjectLayer layer;
            if (matchedIndex >= 0) {
                existingUsed[matchedIndex] = true;
                layer = existingLayers.at(matchedIndex);
            } else {
                const QString duplicateOfLayerId = obj.value("duplicateOfLayerId").toString();
                layer = findAnyById(duplicateOfLayerId);
                if (layer.id.isEmpty()) {
                    layer.texture = SkinTexture(m_session.project.textureWidth(), m_session.project.textureHeight());
                }
            }

            QString finalId = layer.id;
            if (!requestedId.isEmpty() && !reservedIds.contains(requestedId)) {
                finalId = requestedId;
            }
            if (finalId.isEmpty()) {
                finalId = QUuid::createUuid().toString(QUuid::WithoutBraces);
            }
            layer.id = finalId;
            reservedIds.insert(finalId);

            layer.name = obj.value("label").toString(obj.value("name").toString(layer.name.isEmpty() ? layer.id : layer.name));
            layer.kind = kind;
            layer.visible = obj.value("isVisible").toBool(obj.value("visible").toBool(true));
            layer.opacityPercent = qBound(0,
                                          obj.value("opacityPercent").toInt(layer.opacityPercent > 0 ? layer.opacityPercent : 100),
                                          100);
            layer.locked = (kind == QStringLiteral("Base") || kind == QStringLiteral("Overlay"))
                ? false
                : obj.value("locked").toBool(false);
            if (!layer.texture.isValid()) {
                layer.texture = SkinTexture(m_session.project.textureWidth(), m_session.project.textureHeight());
            }
            rebuilt.push_back(layer);
            ++logicalIndex;
        }

        if (rebuilt.isEmpty()) {
            rebuilt = existingLayers;
        }

        if (!rebuilt.isEmpty()) {
            m_session.project.layers = rebuilt;
            if (m_session.project.findLayer(m_session.project.selectedLayerId) == nullptr) {
                m_session.project.selectedLayerId = rebuilt.constLast().id;
            }
            syncLayerStateJsonFromLayers();
            const LayerStackState afterState {
                m_session.project.layers,
                m_session.project.selectedLayerId,
                m_session.project.layerStateJson
            };
            recordLayerStackCommand(beforeState, afterState);
            updateTextureDataUrl();
            emit layerStateChanged();
        }
    }

    emit layerStateJsonChanged();
}

void EditorPresenter::setProjectSetupMetadata(const QString &templateId, const QString &templateUsername)
{
    if (!m_hasProject) {
        return;
    }
    m_session.project.templateId = templateId.trimmed().isEmpty() ? QStringLiteral("skinlab_default") : templateId.trimmed();
    m_session.project.templateUsername = templateUsername.trimmed();
    emit projectChanged();
}

ProjectLayer *EditorPresenter::activeProjectLayer()
{
    return m_session.project.activeLayer();
}

const ProjectLayer *EditorPresenter::activeProjectLayer() const
{
    return m_session.project.activeLayer();
}

QImage EditorPresenter::compositedImageWithVisibility() const
{
    QImage preview(m_session.project.textureWidth(), m_session.project.textureHeight(), QImage::Format_RGBA8888);
    preview.fill(Qt::transparent);
    QPainter painter(&preview);
    painter.setCompositionMode(QPainter::CompositionMode_SourceOver);

    for (int i = m_session.project.layers.size() - 1; i >= 0; --i) {
        const ProjectLayer &layer = m_session.project.layers.at(i);
        if (!layer.visible || !layer.texture.isValid()) {
            continue;
        }
        int opacity = qBound(0, layer.opacityPercent, 100);
        if (layer.kind == QStringLiteral("Base")) {
            if (!m_session.editorState.layer.baseVisible) {
                continue;
            }
            opacity = (opacity * qBound(0, m_session.editorState.layer.baseOpacityPercent, 100)) / 100;
        } else if (layer.kind == QStringLiteral("Overlay")) {
            if (!m_session.editorState.layer.overlayVisible) {
                continue;
            }
            opacity = (opacity * qBound(0, m_session.editorState.layer.overlayOpacityPercent, 100)) / 100;
        }
        if (opacity <= 0) {
            continue;
        }
        painter.setOpacity(opacity / 100.0);
        painter.drawImage(0, 0, layer.texture.toImage());
    }
    painter.end();
    return preview;
}

QVector<PixelDelta> EditorPresenter::computeDiff(const QImage &before, const QImage &after) const
{
    QVector<PixelDelta> out;
    if (before.size() != after.size()) {
        return out;
    }
    out.reserve((before.width() * before.height()) / 10);
    for (int y = 0; y < before.height(); ++y) {
        for (int x = 0; x < before.width(); ++x) {
            const QColor b = before.pixelColor(x, y);
            const QColor a = after.pixelColor(x, y);
            if (b == a) {
                continue;
            }
            PixelDelta delta;
            delta.x = x;
            delta.y = y;
            delta.before = PixelColor::fromQColor(b);
            delta.after = PixelColor::fromQColor(a);
            out.push_back(delta);
        }
    }
    return out;
}

void EditorPresenter::applyCommand(const EditCommand &command, bool useAfter)
{
    if (!command.isValid()) {
        return;
    }

    if (command.isLayerStackCommand()) {
        const LayerStackState &state = useAfter ? command.afterLayerStack() : command.beforeLayerStack();
        m_session.project.layers = state.layers;
        m_session.project.selectedLayerId = state.selectedLayerId;
        m_session.project.layerStateJson = state.layerStateJson;
        return;
    }

    ProjectLayer *layer = m_session.project.findLayer(command.layerId());
    if (layer == nullptr) {
        return;
    }
    for (const PixelDelta &delta : command.changes()) {
        layer->texture.setPixel(delta.x, delta.y, useAfter ? delta.after : delta.before);
    }
}

void EditorPresenter::applyAt(const PixelPoint &point)
{
    if (!isPointEditable(point)) {
        return;
    }

    const ToolKind activeTool = m_session.editorState.tool.activeTool;
    const bool hasSelection = m_session.editorState.selection.hasSelection;
    const bool restrictToSelection = hasSelection
        && (activeTool == ToolKind::Brush
            || activeTool == ToolKind::Eraser
            || activeTool == ToolKind::Fill
            || activeTool == ToolKind::ReplaceColor);
    if (restrictToSelection && !selectionContains(point)) {
        return;
    }

    ProjectLayer *layer = activeProjectLayer();
    if (layer == nullptr) {
        return;
    }
    const QString layerId = layer->id;
    const QImage before = layer->texture.toImage();

    switch (activeTool) {
    case ToolKind::Brush:
    {
        PixelColor brushColor = m_activeColor;
        brushColor.a = (brushColor.a * m_session.editorState.tool.brushOpacityPercent) / 100;
        BrushOp::apply(layer->texture,
                       point,
                       m_session.editorState.tool.brushSize,
                       m_session.editorState.tool.brushRoundingPercent,
                       brushColor);
        break;
    }
    case ToolKind::Eraser:
        EraseOp::apply(layer->texture,
                       point,
                       m_session.editorState.tool.brushSize,
                       m_session.editorState.tool.brushRoundingPercent);
        break;
    case ToolKind::Fill:
        if (m_session.editorState.tool.fillContiguous) {
            FillToolOp::applyContiguous(layer->texture, point, m_activeColor);
        } else {
            UvRegion targetRegion {};
            if (findSurfaceRegionForPoint(m_session.project.format, point, targetRegion)) {
                FillToolOp::applyFillRect(layer->texture,
                                          m_activeColor,
                                          targetRegion.x,
                                          targetRegion.y,
                                          targetRegion.w,
                                          targetRegion.h);
            }
        }
        break;
    case ToolKind::Eyedropper:
        pickColor(point.x, point.y);
        break;
    case ToolKind::ReplaceColor:
        ReplaceColorOp::apply(layer->texture,
                              layer->texture.pixel(point.x, point.y),
                              m_activeColor,
                              m_session.editorState.tool.tolerance);
        break;
    case ToolKind::Selection:
    case ToolKind::Move:
        break;
    }

    if (m_session.editorState.tool.mirrorEnabled && activeTool != ToolKind::Eyedropper) {
        const PixelPoint mirrored = m_session.editorState.tool.mirrorLimbPairs
            ? mapLimbMirrorPoint(point)
            : MirrorMap::horizontal(m_session.project.textureWidth(), point);
        if (isPointEditable(mirrored) && (!restrictToSelection || selectionContains(mirrored))) {
            if (activeTool == ToolKind::Brush) {
                PixelColor brushColor = m_activeColor;
                brushColor.a = (brushColor.a * m_session.editorState.tool.brushOpacityPercent) / 100;
                BrushOp::apply(layer->texture,
                               mirrored,
                               m_session.editorState.tool.brushSize,
                               m_session.editorState.tool.brushRoundingPercent,
                               brushColor);
            } else if (activeTool == ToolKind::Eraser) {
                EraseOp::apply(layer->texture,
                               mirrored,
                               m_session.editorState.tool.brushSize,
                               m_session.editorState.tool.brushRoundingPercent);
            }
        }
    }

    QImage after = layer->texture.toImage();
    if (restrictToSelection) {
        const int left = m_session.editorState.selection.x;
        const int top = m_session.editorState.selection.y;
        const int right = left + m_session.editorState.selection.width;
        const int bottom = top + m_session.editorState.selection.height;
        for (int y = 0; y < after.height(); ++y) {
            for (int x = 0; x < after.width(); ++x) {
                if (x >= left && x < right && y >= top && y < bottom) {
                    continue;
                }
                after.setPixel(x, y, before.pixel(x, y));
            }
        }
        layer->texture = SkinTexture::fromImage(after);
    }

    if (before != after) {
        recordCommand(layerId, before, after);
        updateTextureDataUrl();
    }
}

void EditorPresenter::recordCommand(const QString &layerId, const QImage &before, const QImage &after)
{
    if (layerId.isEmpty()) {
        return;
    }
    const QVector<PixelDelta> changes = computeDiff(before, after);
    if (changes.isEmpty()) {
        return;
    }
    m_session.history.push(EditCommand(layerId, changes));
}

void EditorPresenter::recordLayerStackCommand(const LayerStackState &before, const LayerStackState &after)
{
    if (areLayerStacksEqual(before, after)) {
        return;
    }
    m_session.history.push(EditCommand(before, after));
}

bool EditorPresenter::isInsideTexture(const PixelPoint &point) const
{
    if (!m_hasProject) {
        return false;
    }
    return point.x >= 0
        && point.y >= 0
        && point.x < m_session.project.textureWidth()
        && point.y < m_session.project.textureHeight();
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

    if (point.x == m_selectionAnchor.x && point.y == m_selectionAnchor.y) {
        m_session.editorState.selection = {};
        emit selectionChanged();
        return;
    }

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
    ProjectLayer *layer = activeProjectLayer();
    if (layer == nullptr) {
        m_isMovingSelection = false;
        return;
    }
    m_moveBeforeImage = layer->texture.toImage();
    m_lastMoveTargetX = -1;
    m_lastMoveTargetY = -1;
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

    ProjectLayer *layer = activeProjectLayer();
    const QString layerId = layer != nullptr ? layer->id : QString();
    const QImage after = layer != nullptr ? layer->texture.toImage() : QImage();
    if (!m_moveBeforeImage.isNull() && after != m_moveBeforeImage) {
        recordCommand(layerId, m_moveBeforeImage, after);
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

    if (targetX == m_lastMoveTargetX && targetY == m_lastMoveTargetY) {
        return;
    }
    m_lastMoveTargetX = targetX;
    m_lastMoveTargetY = targetY;

    QImage nextImage = m_moveBeforeImage;
    const QImage selectedPixels = m_moveBeforeImage.copy(baseRect);
    {
        QPainter p(&nextImage);
        p.setCompositionMode(QPainter::CompositionMode_Source);
        p.fillRect(baseRect, Qt::transparent);
        p.drawImage(QPoint(targetX, targetY), selectedPixels);
        p.end();
    }

    ProjectLayer *layer = activeProjectLayer();
    if (layer == nullptr) {
        return;
    }
    layer->texture = SkinTexture::fromImage(nextImage);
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
    m_session.project.ensureLayerStack();

    QImage preview(m_session.project.textureWidth(), m_session.project.textureHeight(), QImage::Format_RGBA8888);
    preview.fill(Qt::transparent);
    QPainter painter(&preview);
    painter.setCompositionMode(QPainter::CompositionMode_SourceOver);

    for (int i = m_session.project.layers.size() - 1; i >= 0; --i) {
        const ProjectLayer &layer = m_session.project.layers.at(i);
        if (!layer.visible || !layer.texture.isValid()) {
            continue;
        }

        bool layerEnabled = true;
        int layerOpacity = qBound(0, layer.opacityPercent, 100);
        if (layer.kind == QStringLiteral("Base")) {
            layerEnabled = m_session.editorState.layer.baseVisible;
            layerOpacity = (layerOpacity * qBound(0, m_session.editorState.layer.baseOpacityPercent, 100)) / 100;
        } else if (layer.kind == QStringLiteral("Overlay")) {
            layerEnabled = m_session.editorState.layer.overlayVisible;
            layerOpacity = (layerOpacity * qBound(0, m_session.editorState.layer.overlayOpacityPercent, 100)) / 100;
        } else {
            const int gateOpacity = qMin(qBound(0, m_session.editorState.layer.baseOpacityPercent, 100),
                                         qBound(0, m_session.editorState.layer.overlayOpacityPercent, 100));
            layerEnabled = m_session.editorState.layer.baseVisible || m_session.editorState.layer.overlayVisible;
            layerOpacity = (layerOpacity * gateOpacity) / 100;
        }

        if (!layerEnabled || layerOpacity <= 0) {
            continue;
        }

        painter.setOpacity(layerOpacity / 100.0);
        painter.drawImage(0, 0, layer.texture.toImage());
    }
    painter.end();

    for (int y = 0; y < preview.height(); ++y) {
        for (int x = 0; x < preview.width(); ++x) {
            const PixelPoint point {x, y};
            if (!isPointPartVisible(point)) {
                preview.setPixelColor(x, y, QColor(0, 0, 0, 0));
            }
        }
    }

    m_session.project.texture = SkinTexture::fromImage(preview);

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

void EditorPresenter::syncLayerStateJsonFromLayers()
{
    for (ProjectLayer &layer : m_session.project.layers) {
        if (layer.kind == QStringLiteral("Base") || layer.kind == QStringLiteral("Overlay")) {
            layer.locked = false;
        }
    }
    m_session.project.layerStateJson = layerStateJsonFromLayers(m_session.project.layers);
}

bool EditorPresenter::isPointEditable(const PixelPoint &point) const
{
    const ProjectLayer *layer = activeProjectLayer();
    if (layer == nullptr || !layer->visible) {
        return false;
    }

    const QString coreBaseId = m_session.project.firstLayerIdByKind(QStringLiteral("Base"));
    const QString coreOverlayId = m_session.project.firstLayerIdByKind(QStringLiteral("Overlay"));
    const bool isCoreBaseLayer = (layer->kind == QStringLiteral("Base") && layer->id == coreBaseId);
    const bool isCoreOverlayLayer = (layer->kind == QStringLiteral("Overlay") && layer->id == coreOverlayId);

    if (layer->kind == QStringLiteral("Base")) {
        if (!m_session.editorState.layer.baseVisible) {
            return false;
        }
        if (isCoreBaseLayer && !isPointInLayer(point, LayerType::Base)) {
            return false;
        }
    } else if (layer->kind == QStringLiteral("Overlay")) {
        if (!m_session.editorState.layer.overlayVisible) {
            return false;
        }
        if (isCoreOverlayLayer && !isPointInLayer(point, LayerType::Overlay)) {
            return false;
        }
    } else if (layer->kind == QStringLiteral("Both")) {
        if (!m_session.editorState.layer.baseVisible && !m_session.editorState.layer.overlayVisible) {
            return false;
        }
    } else {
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

    return MirrorMap::horizontal(m_session.project.textureWidth(), point);
}

}
