#include "ExportService.h"

#include "../domain/ValidationService.h"

namespace skinlab {

ValidationResult ExportService::exportPng(const SkinProject &project, const QString &path)
{
    const ValidationResult validation = ValidationService::validateProject(project);
    if (!validation.ok) {
        return validation;
    }

    if (!project.texture.toImage().save(path, "PNG")) {
        return ValidationResult::failure(QStringLiteral("Failed to write PNG file."));
    }

    return ValidationResult::success();
}

}
