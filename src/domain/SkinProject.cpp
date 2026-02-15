#include "SkinProject.h"

#include <QUuid>

namespace skinlab {

int SkinProject::width() const
{
    return format == SkinFormat::Format64x64 ? 64 : 64;
}

int SkinProject::height() const
{
    return format == SkinFormat::Format64x64 ? 64 : 32;
}

SkinProject SkinProject::createBlank(const QString &projectName, SkinFormat projectFormat, SkinModelType projectModel)
{
    SkinProject project;
    project.id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    project.name = projectName;
    project.format = projectFormat;
    project.model = projectModel;
    project.texture = SkinTexture(64, projectFormat == SkinFormat::Format64x64 ? 64 : 32);
    project.updatedAt = QDateTime::currentDateTimeUtc();
    return project;
}

}
