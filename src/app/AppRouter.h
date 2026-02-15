#pragma once

#include <QObject>

namespace skinlab {

class AppRouter : public QObject {
    Q_OBJECT
    Q_PROPERTY(int currentView READ currentView NOTIFY currentViewChanged)

public:
    enum View {
        ProjectManager = 0,
        NewProject = 1,
        Editor = 2
    };
    Q_ENUM(View)

    explicit AppRouter(QObject *parent = nullptr);

    [[nodiscard]] int currentView() const;
    Q_INVOKABLE void goToProjectManager();
    Q_INVOKABLE void goToNewProject();
    Q_INVOKABLE void goToEditor();

signals:
    void currentViewChanged();

private:
    View m_currentView {ProjectManager};
};

}
