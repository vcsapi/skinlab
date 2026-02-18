#pragma once

#include "SkinFormat.h"
#include "SkinModelType.h"
#include "SkinTexture.h"

#include <QDateTime>
#include <QString>
#include <QVector>

namespace skinlab {

struct ProjectLayer {
    QString id;
    QString name;
    QString kind;
    bool visible {true};
    int opacityPercent {100};
    bool locked {false};
    SkinTexture texture;
};

class SkinProject {
public:
    QString id;
    QString name;
    SkinFormat format {SkinFormat::Format64x64};
    SkinModelType model {SkinModelType::Steve};
    QString templateId {QStringLiteral("skinlab_default")};
    QString templateUsername;
    SkinTexture texture;
    QString filePath;
    QString layerStateJson;
    QVector<ProjectLayer> layers;
    QString selectedLayerId;
    QDateTime updatedAt;

    [[nodiscard]] int width() const;
    [[nodiscard]] int height() const;
    [[nodiscard]] int textureWidth() const;
    [[nodiscard]] int textureHeight() const;
    [[nodiscard]] bool hasLayerStack() const;
    void ensureLayerStack();
    [[nodiscard]] QImage compositedImage() const;
    [[nodiscard]] ProjectLayer *findLayer(const QString &layerId);
    [[nodiscard]] const ProjectLayer *findLayer(const QString &layerId) const;
    [[nodiscard]] ProjectLayer *activeLayer();
    [[nodiscard]] const ProjectLayer *activeLayer() const;
    [[nodiscard]] QString firstLayerIdByKind(const QString &kind) const;

    static SkinProject createBlank(const QString &name, SkinFormat format, SkinModelType model);
};

}
