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

namespace skinlab {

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

ValidationResult ProjectRepository::save(SkinProject &project, const QString &path) const
{
    const ValidationResult validation = ValidationService::validateProject(project);
    if (!validation.ok) {
        return validation;
    }

    QDir().mkpath(path);
    const QString pngPath = path + "/skin.png";
    const QString metaPath = path + "/project.json";

    if (!project.texture.toImage().save(pngPath, "PNG")) {
        return ValidationResult::failure(QStringLiteral("Failed to save skin texture."));
    }

    QSaveFile meta(metaPath);
    if (!meta.open(QIODevice::WriteOnly)) {
        return ValidationResult::failure(QStringLiteral("Failed to save project metadata."));
    }

    QJsonObject obj;
    obj["id"] = project.id;
    obj["name"] = project.name;
    obj["format"] = skinFormatToString(project.format);
    obj["model"] = skinModelToString(project.model);
    obj["updatedAt"] = project.updatedAt.toString(Qt::ISODate);
    obj["layerStateJson"] = project.layerStateJson;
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

    QImage image(path + "/skin.png");
    const ValidationResult imageValidation = ValidationService::validateImage(image);
    if (!imageValidation.ok) {
        return imageValidation;
    }

    const QJsonObject obj = doc.object();
    const QString formatStr = obj.value("format").toString("64x64");
    const QString modelStr = obj.value("model").toString("Steve");
    projectOut = SkinProject::createBlank(obj.value("name").toString("Project"),
                                          formatStr == "64x32" ? SkinFormat::Format64x32 : SkinFormat::Format64x64,
                                          modelStr == "Alex" ? SkinModelType::Alex : SkinModelType::Steve);
    projectOut.id = obj.value("id").toString(projectOut.id);
    projectOut.texture = SkinTexture::fromImage(image);
    projectOut.filePath = path;
    projectOut.layerStateJson = obj.value("layerStateJson").toString();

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

}
