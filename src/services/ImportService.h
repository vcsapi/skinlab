#pragma once

#include "../domain/SkinProject.h"
#include "../domain/ValidationResult.h"

#include <QString>

namespace skinlab {

class ImportService {
public:
    static ValidationResult importPng(const QString &path, SkinProject &projectOut);
};

}
