#include "AppRouter.h"

namespace skinlab {

AppRouter::AppRouter(QObject *parent)
    : QObject(parent)
{
}

int AppRouter::currentView() const
{
    return static_cast<int>(m_currentView);
}

void AppRouter::goToProjectManager()
{
    if (m_currentView == ProjectManager) {
        return;
    }
    m_currentView = ProjectManager;
    emit currentViewChanged();
}

void AppRouter::goToNewProject()
{
    if (m_currentView == NewProject) {
        return;
    }
    m_currentView = NewProject;
    emit currentViewChanged();
}

void AppRouter::goToEditor()
{
    if (m_currentView == Editor) {
        return;
    }
    m_currentView = Editor;
    emit currentViewChanged();
}

}
