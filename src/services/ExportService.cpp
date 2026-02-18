#include "ExportService.h"

#include "../domain/ValidationService.h"

namespace skinlab {

ValidationResult ExportService::exportPng(const SkinProject &project, const QString &path)
{
    const ValidationResult validation = ValidationService::validateProject(project);
    if (!validation.ok) {
        return validation;
    }

    const QImage output = project.hasLayerStack() ? project.compositedImage() : project.texture.toImage();
    if (!output.save(path, "PNG")) {
        return ValidationResult::failure(QStringLiteral("Failed to write PNG file."));
    }

    return ValidationResult::success();
}

}
