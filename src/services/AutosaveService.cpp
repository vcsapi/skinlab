#include "AutosaveService.h"

#include "../domain/ValidationService.h"

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QSaveFile>
#include <QStandardPaths>

namespace skinlab {

static QString snapshotDir()
{
    const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/autosave";
    QDir().mkpath(dir);
    return dir;
}

static QString snapshotTexturePath()
{
    return snapshotDir() + "/skin_autosave.png";
}

static QString snapshotMetaPath()
{
    return snapshotDir() + "/project_autosave.json";
}

static QString snapshotLayersDir()
{
    const QString dir = snapshotDir() + "/layers";
    QDir().mkpath(dir);
    return dir;
}

ValidationResult AutosaveService::writeSnapshot(const SkinProject &project)
{
    const ValidationResult validation = ValidationService::validateProject(project);
    if (!validation.ok) {
        return validation;
    }

    QSaveFile textureFile(snapshotTexturePath());
    if (!textureFile.open(QIODevice::WriteOnly)) {
        return ValidationResult::failure(QStringLiteral("Could not open autosave file."));
    }

    textureFile.write(project.texture.toPngBytes());
    if (!textureFile.commit()) {
        return ValidationResult::failure(QStringLiteral("Could not commit autosave."));
    }

    QSaveFile metaFile(snapshotMetaPath());
    if (!metaFile.open(QIODevice::WriteOnly)) {
        return ValidationResult::failure(QStringLiteral("Could not open autosave metadata."));
    }

    QJsonObject obj;
    obj["id"] = project.id;
    obj["name"] = project.name;
    obj["format"] = skinFormatToString(project.format);
    obj["model"] = skinModelToString(project.model);
    obj["updatedAt"] = project.updatedAt.toString(Qt::ISODate);
    obj["filePath"] = project.filePath;
    obj["layerStateJson"] = project.layerStateJson;
    QJsonArray layersArray;
    for (const ProjectLayer &layer : project.layers) {
        if (!layer.texture.isValid() || layer.id.isEmpty()) {
            continue;
        }
        const QString layerPath = snapshotLayersDir() + "/" + layer.id + ".png";
        QSaveFile layerFile(layerPath);
        if (!layerFile.open(QIODevice::WriteOnly)) {
            return ValidationResult::failure(QStringLiteral("Could not open autosave layer file."));
        }
        layerFile.write(layer.texture.toPngBytes());
        if (!layerFile.commit()) {
            return ValidationResult::failure(QStringLiteral("Could not commit autosave layer file."));
        }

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
    obj["selectedLayerId"] = project.selectedLayerId;
    metaFile.write(QJsonDocument(obj).toJson(QJsonDocument::Compact));
    if (!metaFile.commit()) {
        return ValidationResult::failure(QStringLiteral("Could not commit autosave metadata."));
    }

    return ValidationResult::success();
}

bool AutosaveService::hasSnapshot()
{
    return QFile::exists(snapshotTexturePath());
}

ValidationResult AutosaveService::restoreSnapshot(SkinProject &projectOut)
{
    QImage image(snapshotTexturePath());
    const ValidationResult validation = ValidationService::validateImage(image);
    if (!validation.ok) {
        return validation;
    }

    SkinFormat formatFromImage = image.height() == 64 ? SkinFormat::Format64x64 : SkinFormat::Format64x32;
    QString recoveredName = QStringLiteral("Recovered Project");
    SkinModelType recoveredModel = SkinModelType::Steve;
    QString recoveredId;
    QString recoveredFilePath;
    QString recoveredLayerState;
    QDateTime recoveredUpdatedAt = QDateTime::currentDateTimeUtc();
    QVector<ProjectLayer> recoveredLayers;
    QString recoveredSelectedLayerId;

    QFile metaFile(snapshotMetaPath());
    if (metaFile.open(QIODevice::ReadOnly)) {
        const QJsonDocument metaDoc = QJsonDocument::fromJson(metaFile.readAll());
        if (metaDoc.isObject()) {
            const QJsonObject obj = metaDoc.object();
            recoveredName = obj.value("name").toString(recoveredName);
            recoveredId = obj.value("id").toString();
            recoveredFilePath = obj.value("filePath").toString();
            recoveredLayerState = obj.value("layerStateJson").toString();
            const QJsonArray layersArray = obj.value("layers").toArray();

            const QString model = obj.value("model").toString("Steve");
            recoveredModel = (model == QStringLiteral("Alex")) ? SkinModelType::Alex : SkinModelType::Steve;

            const QString format = obj.value("format").toString();
            if (format == QStringLiteral("64x32")) {
                formatFromImage = SkinFormat::Format64x32;
            } else if (format == QStringLiteral("64x64")) {
                formatFromImage = SkinFormat::Format64x64;
            }

            const QDateTime parsedUpdatedAt = QDateTime::fromString(obj.value("updatedAt").toString(),
                                                                    Qt::ISODate);
            if (parsedUpdatedAt.isValid()) {
                recoveredUpdatedAt = parsedUpdatedAt;
            }

            for (const QJsonValue &value : layersArray) {
                if (!value.isObject()) {
                    continue;
                }
                const QJsonObject layerObj = value.toObject();
                const QString layerId = layerObj.value("id").toString();
                const QString texRelPath = layerObj.value("texture").toString();
                if (layerId.isEmpty() || texRelPath.isEmpty()) {
                    continue;
                }
                QImage layerImage(snapshotDir() + "/" + texRelPath);
                const ValidationResult layerValidation = ValidationService::validateImage(layerImage);
                if (!layerValidation.ok) {
                    continue;
                }
                ProjectLayer layer;
                layer.id = layerId;
                layer.name = layerObj.value("name").toString(layerId);
                layer.kind = layerObj.value("kind").toString("Both");
                layer.visible = layerObj.value("visible").toBool(true);
                layer.opacityPercent = qBound(0, layerObj.value("opacityPercent").toInt(100), 100);
                layer.locked = layerObj.value("locked").toBool(false);
                layer.texture = SkinTexture::fromImage(layerImage);
                recoveredLayers.push_back(layer);
            }
            recoveredSelectedLayerId = obj.value("selectedLayerId").toString();
        }
    }

    projectOut = SkinProject::createBlank(recoveredName, formatFromImage, recoveredModel);
    if (!recoveredId.isEmpty()) {
        projectOut.id = recoveredId;
    }
    projectOut.texture = SkinTexture::fromImage(image);
    projectOut.filePath = recoveredFilePath;
    projectOut.layerStateJson = recoveredLayerState;
    projectOut.updatedAt = recoveredUpdatedAt;
    if (!recoveredLayers.isEmpty()) {
        projectOut.layers = recoveredLayers;
        projectOut.selectedLayerId = recoveredSelectedLayerId;
        if (projectOut.selectedLayerId.isEmpty()) {
            projectOut.selectedLayerId = projectOut.layers.constLast().id;
        }
        projectOut.texture = SkinTexture::fromImage(projectOut.compositedImage());
    } else {
        projectOut.ensureLayerStack();
    }
    return ValidationResult::success();
}

void AutosaveService::clearSnapshot()
{
    QFile::remove(snapshotTexturePath());
    QFile::remove(snapshotMetaPath());
    QDir(snapshotLayersDir()).removeRecursively();
}

}
