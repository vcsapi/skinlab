#pragma once

#include "SkinFormat.h"
#include "SkinModelType.h"
#include "SkinTexture.h"

#include <QDateTime>
#include <QString>

namespace skinlab {

class SkinProject {
public:
    QString id;
    QString name;
    SkinFormat format {SkinFormat::Format64x64};
    SkinModelType model {SkinModelType::Steve};
    SkinTexture texture;
    QString filePath;
    QString layerStateJson;
    QDateTime updatedAt;

    [[nodiscard]] int width() const;
    [[nodiscard]] int height() const;

    static SkinProject createBlank(const QString &name, SkinFormat format, SkinModelType model);
};

}
