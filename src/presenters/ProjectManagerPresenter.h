#pragma once

#include "../services/ProjectRepository.h"

#include <QObject>
#include <QStringList>

namespace skinlab {

class ProjectManagerPresenter : public QObject {
    Q_OBJECT
    Q_PROPERTY(QStringList recentProjects READ recentProjects NOTIFY recentProjectsChanged)

public:
    explicit ProjectManagerPresenter(QObject *parent = nullptr);

    [[nodiscard]] QStringList recentProjects() const;
    Q_INVOKABLE void refresh();
    Q_INVOKABLE bool deleteProject(const QString &path);
    Q_INVOKABLE bool duplicateProject(const QString &path);

signals:
    void recentProjectsChanged();

private:
    ProjectRepository m_repository;
    QStringList m_recentProjects;
};

}
