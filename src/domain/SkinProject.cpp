#include "SkinProject.h"

#include <QPainter>
#include <QUuid>

namespace skinlab {

int SkinProject::width() const
{
    return format == SkinFormat::Format64x64 ? 64 : 64;
}

int SkinProject::height() const
{
    return format == SkinFormat::Format64x64 ? 64 : 32;
}

SkinProject SkinProject::createBlank(const QString &projectName, SkinFormat projectFormat, SkinModelType projectModel)
{
    SkinProject project;
    project.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    project.name = projectName;
    project.format = projectFormat;
    project.model = projectModel;
    project.texture = SkinTexture(64, projectFormat == SkinFormat::Format64x64 ? 64 : 32);
    project.updatedAt = QDateTime::currentDateTimeUtc();
    project.ensureLayerStack();
    return project;
}

int SkinProject::textureWidth() const
{
    return 64;
}

int SkinProject::textureHeight() const
{
    return format == SkinFormat::Format64x64 ? 64 : 32;
}

bool SkinProject::hasLayerStack() const
{
    return !layers.isEmpty();
}

void SkinProject::ensureLayerStack()
{
    if (!layers.isEmpty()) {
        if (selectedLayerId.isEmpty()) {
            selectedLayerId = layers.constLast().id;
        }
        return;
    }

    ProjectLayer base;
    base.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    base.name = QStringLiteral("Base");
    base.kind = QStringLiteral("Base");
    base.visible = true;
    base.opacityPercent = 100;
    base.locked = false;
    base.texture = texture;

    ProjectLayer overlay;
    overlay.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    overlay.name = QStringLiteral("Overlay");
    overlay.kind = QStringLiteral("Overlay");
    overlay.visible = true;
    overlay.opacityPercent = 100;
    overlay.locked = false;
    overlay.texture = SkinTexture(textureWidth(), textureHeight());

    layers = {base, overlay};
    selectedLayerId = base.id;
}

QImage SkinProject::compositedImage() const
{
    QImage result(textureWidth(), textureHeight(), QImage::Format_RGBA8888);
    result.fill(Qt::transparent);
    QPainter painter(&result);
    painter.setCompositionMode(QPainter::CompositionMode_SourceOver);

    for (int i = layers.size() - 1; i >= 0; --i) {
        const ProjectLayer &layer = layers.at(i);
        if (!layer.visible || !layer.texture.isValid()) {
            continue;
        }
        painter.setOpacity(qBound(0, layer.opacityPercent, 100) / 100.0);
        painter.drawImage(0, 0, layer.texture.toImage());
    }
    painter.end();
    return result;
}

ProjectLayer *SkinProject::findLayer(const QString &layerId)
{
    for (ProjectLayer &layer : layers) {
        if (layer.id == layerId) {
            return &layer;
        }
    }
    return nullptr;
}

const ProjectLayer *SkinProject::findLayer(const QString &layerId) const
{
    for (const ProjectLayer &layer : layers) {
        if (layer.id == layerId) {
            return &layer;
        }
    }
    return nullptr;
}

ProjectLayer *SkinProject::activeLayer()
{
    ensureLayerStack();
    ProjectLayer *layer = findLayer(selectedLayerId);
    if (layer != nullptr) {
        return layer;
    }
    selectedLayerId = layers.constLast().id;
    return findLayer(selectedLayerId);
}

const ProjectLayer *SkinProject::activeLayer() const
{
    const ProjectLayer *layer = findLayer(selectedLayerId);
    if (layer != nullptr) {
        return layer;
    }
    return layers.isEmpty() ? nullptr : &layers.constLast();
}

QString SkinProject::firstLayerIdByKind(const QString &kind) const
{
    for (int i = layers.size() - 1; i >= 0; --i) {
        if (layers.at(i).kind == kind) {
            return layers.at(i).id;
        }
    }
    return {};
}

}
