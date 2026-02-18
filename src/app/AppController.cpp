#include "AppController.h"

namespace skinlab {

AppController::AppController(QObject *parent)
    : QObject(parent)
{
}

AppRouter *AppController::router()
{
    return &m_router;
}

ProjectManagerPresenter *AppController::projectManagerPresenter()
{
    return &m_projectManagerPresenter;
}

NewProjectPresenter *AppController::newProjectPresenter()
{
    return &m_newProjectPresenter;
}

EditorPresenter *AppController::editorPresenter()
{
    return &m_editorPresenter;
}

void AppController::startNewProject()
{
    m_router.goToNewProject();
}

void AppController::createProjectAndOpenEditor()
{
    m_editorPresenter.createBlankProject(m_newProjectPresenter.projectName(),
                                         m_newProjectPresenter.format(),
                                         m_newProjectPresenter.model());
    m_editorPresenter.setProjectSetupMetadata(m_newProjectPresenter.selectedTemplateId(),
                                              m_newProjectPresenter.importUsername());
    m_router.goToEditor();
}

bool AppController::openRecentProject(const QString &path)
{
    if (m_editorPresenter.openProject(path)) {
        m_router.goToEditor();
        return true;
    }
    return false;
}

}
