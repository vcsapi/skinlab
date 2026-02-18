#include "ValidationService.h"

namespace skinlab {

ValidationResult ValidationService::validateFormatDimensions(int width, int height)
{
    if (width == 64 && (height == 64 || height == 32)) {
        return ValidationResult::success();
    }
    return ValidationResult::failure(QStringLiteral("Skin must be 64x64 or 64x32 PNG."));
}

ValidationResult ValidationService::validateImage(const QImage &image)
{
    if (image.isNull()) {
        return ValidationResult::failure(QStringLiteral("Unable to load PNG image."));
    }
    return validateFormatDimensions(image.width(), image.height());
}

ValidationResult ValidationService::validateProject(const SkinProject &project)
{
    if (project.name.trimmed().isEmpty()) {
        return ValidationResult::failure(QStringLiteral("Project name cannot be empty."));
    }
    if (project.hasLayerStack()) {
        for (const ProjectLayer &layer : project.layers) {
            if (!layer.texture.isValid()) {
                return ValidationResult::failure(QStringLiteral("Layer texture is empty."));
            }
            if (layer.texture.width() != project.textureWidth() || layer.texture.height() != project.textureHeight()) {
                return ValidationResult::failure(QStringLiteral("Layer texture dimensions do not match project."));
            }
        }
        return validateFormatDimensions(project.textureWidth(), project.textureHeight());
    }
    if (!project.texture.isValid()) {
        return ValidationResult::failure(QStringLiteral("Project texture is empty."));
    }
    return validateFormatDimensions(project.texture.width(), project.texture.height());
}

}
