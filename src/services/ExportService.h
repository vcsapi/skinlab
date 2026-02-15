#pragma once

#include "../domain/SkinProject.h"
#include "../domain/ValidationResult.h"

#include <QString>

namespace skinlab {

class ExportService {
public:
    static ValidationResult exportPng(const SkinProject &project, const QString &path);
};

}
