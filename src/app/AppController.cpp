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

bool AppController::createProjectAndOpenEditor()
{
    const QString templateId = m_newProjectPresenter.selectedTemplateId();

    if (templateId == QStringLiteral("import_file")) {
        if (!m_editorPresenter.importPng(m_newProjectPresenter.importFilePath())) {
            return false;
        }
    } else if (templateId == QStringLiteral("import_username")) {
        if (!m_editorPresenter.importPngByNickname(m_newProjectPresenter.importUsername())) {
            return false;
        }
    } else {
        m_editorPresenter.createBlankProject(m_newProjectPresenter.projectName(),
                                             m_newProjectPresenter.format(),
                                             m_newProjectPresenter.model());
    }

    if (templateId == QStringLiteral("skinlab_default")) {
        m_editorPresenter.applySkinLabDefaultTemplate();
    }
    m_editorPresenter.setProjectSetupMetadata(templateId,
                                              m_newProjectPresenter.importUsername());
    m_router.goToEditor();
    return true;
}

bool AppController::openRecentProject(const QString &path)
{
    if (m_editorPresenter.openProject(path)) {
        m_router.goToEditor();
        return true;
    }
    return false;
}

bool AppController::importSkinByNicknameAtStartup(const QString &nickname)
{
    const QString trimmed = nickname.trimmed();
    if (trimmed.isEmpty()) {
        return false;
    }
    if (!m_editorPresenter.importPngByNickname(trimmed)) {
        return false;
    }
    m_router.goToEditor();
    return true;
}

bool AppController::openPathAtStartup(const QString &path)
{
    const QString trimmed = path.trimmed();
    if (trimmed.isEmpty()) {
        return false;
    }

    const QString lower = trimmed.toLower();
    if (lower.endsWith(QStringLiteral("/project.json")) || lower.endsWith(QStringLiteral("\\project.json"))) {
        QString projectDir = trimmed;
        const int slashForward = projectDir.lastIndexOf('/');
        const int slashBackward = projectDir.lastIndexOf('\\');
        const int slashIndex = slashForward > slashBackward ? slashForward : slashBackward;
        if (slashIndex > 0) {
            projectDir = projectDir.left(slashIndex);
        }
        if (m_editorPresenter.openProject(projectDir)) {
            m_router.goToEditor();
            return true;
        }
        return false;
    }

    if (lower.endsWith(QStringLiteral(".png"))) {
        if (m_editorPresenter.importPng(trimmed)) {
            m_router.goToEditor();
            return true;
        }
        return false;
    }

    if (m_editorPresenter.openProject(trimmed)) {
        m_router.goToEditor();
        return true;
    }

    return false;
}

}
