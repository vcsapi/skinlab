#pragma once

#include "SkinProject.h"
#include "ValidationResult.h"

#include <QImage>

namespace skinlab {

class ValidationService {
public:
    static ValidationResult validateFormatDimensions(int width, int height);
    static ValidationResult validateImage(const QImage &image);
    static ValidationResult validateProject(const SkinProject &project);
};

}
