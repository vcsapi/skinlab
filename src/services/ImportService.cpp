#include "ImportService.h"

#include "../domain/ValidationService.h"

#include <QFileInfo>
#include <QImage>

namespace skinlab {

ValidationResult ImportService::importPng(const QString &path, SkinProject &projectOut)
{
    QImage image(path);
    const ValidationResult validation = ValidationService::validateImage(image);
    if (!validation.ok) {
        return validation;
    }

    const auto format = image.height() == 64 ? SkinFormat::Format64x64 : SkinFormat::Format64x32;
    projectOut = SkinProject::createBlank(QFileInfo(path).completeBaseName(), format, SkinModelType::Steve);
    projectOut.texture = SkinTexture::fromImage(image);
    return ValidationResult::success();
}

}
