#include "NewProjectPresenter.h"
#include <QtGlobal>

namespace skinlab {

NewProjectPresenter::NewProjectPresenter(QObject *parent)
    : QObject(parent)
{
}

QString NewProjectPresenter::projectName() const
{
    return m_projectName;
}

void NewProjectPresenter::setProjectName(const QString &name)
{
    if (m_projectName == name) {
        return;
    }
    m_projectName = name;
    emit projectNameChanged();
}

int NewProjectPresenter::format() const
{
    return static_cast<int>(m_format);
}

void NewProjectPresenter::setFormat(int format)
{
    const auto next = format == 1 ? SkinFormat::Format64x32 : SkinFormat::Format64x64;
    if (m_format == next) {
        return;
    }
    m_format = next;
    emit formatChanged();
}

int NewProjectPresenter::model() const
{
    return static_cast<int>(m_model);
}

void NewProjectPresenter::setModel(int model)
{
    const auto next = model == 1 ? SkinModelType::Alex : SkinModelType::Steve;
    if (m_model == next) {
        return;
    }
    m_model = next;
    emit modelChanged();
}

SkinFormat NewProjectPresenter::selectedFormat() const
{
    return m_format;
}

SkinModelType NewProjectPresenter::selectedModel() const
{
    return m_model;
}

int NewProjectPresenter::templateOption() const
{
    return m_templateOption;
}

void NewProjectPresenter::setTemplateOption(int option)
{
    const int next = qBound(0, option, 3);
    if (m_templateOption == next) {
        return;
    }
    m_templateOption = next;
    emit templateOptionChanged();
}

QString NewProjectPresenter::importUsername() const
{
    return m_importUsername;
}

void NewProjectPresenter::setImportUsername(const QString &username)
{
    if (m_importUsername == username) {
        return;
    }
    m_importUsername = username;
    emit importUsernameChanged();
}

QString NewProjectPresenter::selectedTemplateId() const
{
    switch (m_templateOption) {
    case 0:
        return QStringLiteral("blank_skin");
    case 1:
        return QStringLiteral("skinlab_default");
    case 2:
        return QStringLiteral("import_file");
    case 3:
        return QStringLiteral("import_username");
    default:
        return QStringLiteral("skinlab_default");
    }
}

}
