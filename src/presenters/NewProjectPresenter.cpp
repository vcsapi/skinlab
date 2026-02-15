#include "NewProjectPresenter.h"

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

}
