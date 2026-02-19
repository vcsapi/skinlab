#pragma once

#include "AppRouter.h"
#include "../presenters/EditorPresenter.h"
#include "../presenters/NewProjectPresenter.h"
#include "../presenters/ProjectManagerPresenter.h"

#include <QObject>

namespace skinlab {

class AppController : public QObject {
    Q_OBJECT
    Q_PROPERTY(skinlab::AppRouter *router READ router CONSTANT)
    Q_PROPERTY(skinlab::ProjectManagerPresenter *projectManagerPresenter READ projectManagerPresenter CONSTANT)
    Q_PROPERTY(skinlab::NewProjectPresenter *newProjectPresenter READ newProjectPresenter CONSTANT)
    Q_PROPERTY(skinlab::EditorPresenter *editorPresenter READ editorPresenter CONSTANT)

public:
    explicit AppController(QObject *parent = nullptr);

    [[nodiscard]] AppRouter *router();
    [[nodiscard]] ProjectManagerPresenter *projectManagerPresenter();
    [[nodiscard]] NewProjectPresenter *newProjectPresenter();
    [[nodiscard]] EditorPresenter *editorPresenter();

    Q_INVOKABLE void startNewProject();
    Q_INVOKABLE bool createProjectAndOpenEditor();
    Q_INVOKABLE bool openRecentProject(const QString &path);
    Q_INVOKABLE bool importSkinByNicknameAtStartup(const QString &nickname);
    Q_INVOKABLE bool openPathAtStartup(const QString &path);

private:
    AppRouter m_router;
    ProjectManagerPresenter m_projectManagerPresenter;
    NewProjectPresenter m_newProjectPresenter;
    EditorPresenter m_editorPresenter;
};

}
