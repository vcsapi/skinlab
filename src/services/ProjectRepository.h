#pragma once

#include "../domain/SkinProject.h"
#include "../domain/ValidationResult.h"

#include <QVector>

namespace skinlab {

class ProjectRepository {
public:
    ValidationResult save(SkinProject &project, const QString &path) const;
    ValidationResult load(const QString &path, SkinProject &projectOut) const;
    [[nodiscard]] QVector<QString> loadRecentProjectPaths() const;
    void registerRecentProject(const QString &path) const;
};

}
