#include "ProjectManagerPresenter.h"

namespace skinlab {

ProjectManagerPresenter::ProjectManagerPresenter(QObject *parent)
    : QObject(parent)
{
    refresh();
}

QStringList ProjectManagerPresenter::recentProjects() const
{
    return m_recentProjects;
}

void ProjectManagerPresenter::refresh()
{
    m_recentProjects.clear();
    for (const QString &path : m_repository.loadRecentProjectPaths()) {
        m_recentProjects.push_back(path);
    }
    emit recentProjectsChanged();
}

bool ProjectManagerPresenter::deleteProject(const QString &path)
{
    const ValidationResult result = m_repository.deleteProject(path);
    refresh();
    return result.ok;
}

bool ProjectManagerPresenter::duplicateProject(const QString &path)
{
    QString duplicatedPath;
    const ValidationResult result = m_repository.duplicateProject(path, duplicatedPath);
    refresh();
    return result.ok;
}

}
