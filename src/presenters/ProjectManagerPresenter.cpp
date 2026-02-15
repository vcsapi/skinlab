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

}
