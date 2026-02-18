#pragma once

#include "../domain/SkinProject.h"
#include "../domain/ValidationResult.h"

#include <QImage>
#include <QString>

namespace skinlab {

class ImportService {
public:
    static ValidationResult importPng(const QString &path, SkinProject &projectOut);
    static ValidationResult importImage(const QImage &image, const QString &projectName, SkinProject &projectOut);
};

}
