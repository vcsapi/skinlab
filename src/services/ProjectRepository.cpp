#include "ProjectRepository.h"

#include "../domain/ValidationService.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUuid>

namespace skinlab {

static constexpr int kProjectSchemaVersion = 2;

static QString appDataDir()
{
    QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dir);
    return dir;
}

static QString recentFilePath()
{
    return appDataDir() + "/recent_projects.json";
}

static QString uniqueDuplicatePath(const QString &sourcePath)
{
    const QFileInfo sourceInfo(sourcePath);
    const QString parentPath = sourceInfo.dir().absolutePath();
    const QString baseName = sourceInfo.fileName();

    QString candidate = parentPath + "/" + baseName + " Copy";
    int suffix = 2;
    while (QFileInfo::exists(candidate)) {
        candidate = parentPath + "/" + baseName + " Copy " + QString::number(suffix);
        ++suffix;
    }
    return candidate;
}

ValidationResult ProjectRepository::save(SkinProject &project, const QString &path) const
{
    const ValidationResult validation = ValidationService::validateProject(project);
    if (!validation.ok) {
        return validation;
    }

    QDir().mkpath(path);
    const QString layersDirPath = path + "/layers";
    QDir().mkpath(layersDirPath);
    const QString pngPath = path + "/skin.png";
    const QString metaPath = path + "/project.json";

    project.ensureLayerStack();
    project.texture = SkinTexture::fromImage(project.compositedImage());
    if (!project.texture.toImage().save(pngPath, "PNG")) {
        return ValidationResult::failure(QStringLiteral("Failed to save skin texture."));
    }

    for (const ProjectLayer &layer : project.layers) {
        if (layer.id.isEmpty() || !layer.texture.isValid()) {
            return ValidationResult::failure(QStringLiteral("Layer data is invalid and cannot be saved."));
        }
        const QString layerPngPath = layersDirPath + "/" + layer.id + ".png";
        if (!layer.texture.toImage().save(layerPngPath, "PNG")) {
            return ValidationResult::failure(QStringLiteral("Failed to save layer texture."));
        }
    }

    QSaveFile meta(metaPath);
    if (!meta.open(QIODevice::WriteOnly)) {
        return ValidationResult::failure(QStringLiteral("Failed to save project metadata."));
    }

    QJsonObject obj;
    obj["schemaVersion"] = kProjectSchemaVersion;
    obj["id"] = project.id;
    obj["name"] = project.name;
    obj["format"] = skinFormatToString(project.format);
    obj["model"] = skinModelToString(project.model);
    obj["templateId"] = project.templateId;
    obj["templateUsername"] = project.templateUsername;
    obj["updatedAt"] = project.updatedAt.toString(Qt::ISODate);
    obj["layerStateJson"] = project.layerStateJson;
    obj["selectedLayerId"] = project.selectedLayerId;

    QJsonArray layersArray;
    for (const ProjectLayer &layer : project.layers) {
        QJsonObject layerObj;
        layerObj["id"] = layer.id;
        layerObj["name"] = layer.name;
        layerObj["kind"] = layer.kind;
        layerObj["visible"] = layer.visible;
        layerObj["opacityPercent"] = layer.opacityPercent;
        layerObj["locked"] = layer.locked;
        layerObj["texture"] = QStringLiteral("layers/%1.png").arg(layer.id);
        layersArray.push_back(layerObj);
    }
    obj["layers"] = layersArray;
    meta.write(QJsonDocument(obj).toJson());
    if (!meta.commit()) {
        return ValidationResult::failure(QStringLiteral("Failed to commit project metadata."));
    }

    project.filePath = path;
    registerRecentProject(path);
    return ValidationResult::success();
}

ValidationResult ProjectRepository::load(const QString &path, SkinProject &projectOut) const
{
    QFile meta(path + "/project.json");
    if (!meta.open(QIODevice::ReadOnly)) {
        return ValidationResult::failure(QStringLiteral("Could not open project metadata."));
    }

    const QJsonDocument doc = QJsonDocument::fromJson(meta.readAll());
    if (!doc.isObject()) {
        return ValidationResult::failure(QStringLiteral("Invalid project metadata."));
    }

    const QJsonObject obj = doc.object();
    const int schemaVersion = obj.value("schemaVersion").toInt(1);
    if (schemaVersion > kProjectSchemaVersion) {
        return ValidationResult::failure(QStringLiteral("Project schema version %1 is newer than supported version %2.")
                                         .arg(schemaVersion)
                                         .arg(kProjectSchemaVersion));
    }
    if (schemaVersion < 1) {
        return ValidationResult::failure(QStringLiteral("Invalid project schema version."));
    }

    const QString formatStr = obj.value("format").toString("64x64");
    const QString modelStr = obj.value("model").toString("Steve");
    projectOut = SkinProject::createBlank(obj.value("name").toString("Project"),
                                          formatStr == "64x32" ? SkinFormat::Format64x32 : SkinFormat::Format64x64,
                                          modelStr == "Alex" ? SkinModelType::Alex : SkinModelType::Steve);
    projectOut.id = obj.value("id").toString(projectOut.id);
    projectOut.templateId = obj.value("templateId").toString(QStringLiteral("skinlab_default"));
    projectOut.templateUsername = obj.value("templateUsername").toString();
    projectOut.filePath = path;
    projectOut.layerStateJson = obj.value("layerStateJson").toString();
    projectOut.selectedLayerId = obj.value("selectedLayerId").toString();

    projectOut.layers.clear();
    const QJsonArray layersArray = obj.value("layers").toArray();
    for (const QJsonValue &value : layersArray) {
        if (!value.isObject()) {
            continue;
        }
        const QJsonObject layerObj = value.toObject();
        const QString layerId = layerObj.value("id").toString();
        const QString textureRel = layerObj.value("texture").toString();
        if (layerId.isEmpty() || textureRel.isEmpty()) {
            continue;
        }
        const QString fullLayerPath = path + "/" + textureRel;
        if (!QFileInfo::exists(fullLayerPath)) {
            return ValidationResult::failure(QStringLiteral("Layer texture file is missing: %1").arg(textureRel));
        }
        QImage layerImage(fullLayerPath);
        const ValidationResult layerImageValidation = ValidationService::validateImage(layerImage);
        if (!layerImageValidation.ok) {
            return ValidationResult::failure(QStringLiteral("Layer texture file is invalid: %1").arg(textureRel));
        }

        ProjectLayer layer;
        layer.id = layerId;
        layer.name = layerObj.value("name").toString(layerId);
        layer.kind = layerObj.value("kind").toString("Both");
        layer.visible = layerObj.value("visible").toBool(true);
        layer.opacityPercent = qBound(0, layerObj.value("opacityPercent").toInt(100), 100);
        layer.locked = layerObj.value("locked").toBool(false);
        layer.texture = SkinTexture::fromImage(layerImage);
        projectOut.layers.push_back(layer);
    }

    if (projectOut.layers.isEmpty()) {
        // Legacy project fallback: load flattened skin.png and synthesize default stack.
        const QString legacyTexturePath = path + "/skin.png";
        if (!QFileInfo::exists(legacyTexturePath)) {
            return ValidationResult::failure(QStringLiteral("Missing skin texture: skin.png"));
        }
        QImage image(legacyTexturePath);
        const ValidationResult imageValidation = ValidationService::validateImage(image);
        if (!imageValidation.ok) {
            return ValidationResult::failure(QStringLiteral("Skin texture file is invalid: skin.png"));
        }
        projectOut.texture = SkinTexture::fromImage(image);
        projectOut.layers.clear();
        projectOut.ensureLayerStack();
    } else {
        if (projectOut.selectedLayerId.isEmpty()) {
            projectOut.selectedLayerId = projectOut.layers.constLast().id;
        }
        projectOut.texture = SkinTexture::fromImage(projectOut.compositedImage());
    }

    registerRecentProject(path);
    return ValidationResult::success();
}

QVector<QString> ProjectRepository::loadRecentProjectPaths() const
{
    QFile file(recentFilePath());
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }

    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isArray()) {
        return {};
    }

    QVector<QString> paths;
    const QJsonArray array = doc.array();
    for (const auto &value : array) {
        const QString path = value.toString();
        if (!path.isEmpty() && QFileInfo::exists(path + "/project.json")) {
            paths.push_back(path);
        }
    }
    return paths;
}

void ProjectRepository::registerRecentProject(const QString &path) const
{
    QVector<QString> paths = loadRecentProjectPaths();
    paths.removeAll(path);
    paths.prepend(path);
    while (paths.size() > 10) {
        paths.removeLast();
    }

    QJsonArray arr;
    for (const QString &recent : paths) {
        arr.push_back(recent);
    }

    QSaveFile file(recentFilePath());
    if (!file.open(QIODevice::WriteOnly)) {
        return;
    }
    file.write(QJsonDocument(arr).toJson());
    file.commit();
}

void ProjectRepository::removeRecentProject(const QString &path) const
{
    QVector<QString> paths = loadRecentProjectPaths();
    if (!paths.removeAll(path)) {
        return;
    }

    QJsonArray arr;
    for (const QString &recent : paths) {
        arr.push_back(recent);
    }

    QSaveFile file(recentFilePath());
    if (!file.open(QIODevice::WriteOnly)) {
        return;
    }
    file.write(QJsonDocument(arr).toJson());
    file.commit();
}

ValidationResult ProjectRepository::deleteProject(const QString &path) const
{
    if (path.isEmpty()) {
        return ValidationResult::failure(QStringLiteral("Project path is empty."));
    }
    if (!QFileInfo::exists(path + "/project.json")) {
        removeRecentProject(path);
        return ValidationResult::failure(QStringLiteral("Project metadata was not found."));
    }

    QDir dir(path);
    if (!dir.removeRecursively()) {
        return ValidationResult::failure(QStringLiteral("Failed to delete the project directory."));
    }

    removeRecentProject(path);
    return ValidationResult::success();
}

ValidationResult ProjectRepository::duplicateProject(const QString &sourcePath, QString &duplicatedPathOut) const
{
    if (sourcePath.isEmpty()) {
        return ValidationResult::failure(QStringLiteral("Project path is empty."));
    }

    SkinProject sourceProject;
    const ValidationResult loadResult = load(sourcePath, sourceProject);
    if (!loadResult.ok) {
        return loadResult;
    }

    const QString destinationPath = uniqueDuplicatePath(sourcePath);
    sourceProject.name = sourceProject.name + QStringLiteral(" Copy");
    const ValidationResult saveResult = save(sourceProject, destinationPath);
    if (!saveResult.ok) {
        return saveResult;
    }

    duplicatedPathOut = destinationPath;
    return ValidationResult::success();
}

}
