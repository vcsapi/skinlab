#include "NewProjectPresenter.h"

#include "../domain/SkinProject.h"
#include "../services/ImportService.h"
#include "../services/NicknameImportService.h"

#include <QBuffer>
#include <QByteArray>
#include <QImage>
#include <QtGlobal>

namespace skinlab {

NewProjectPresenter::NewProjectPresenter(QObject *parent)
    : QObject(parent)
{
    refreshPreview(false);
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
    if (m_templateOption != 2 && m_templateOption != 3) {
        refreshPreview(false);
    }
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
    if (m_templateOption != 2 && m_templateOption != 3) {
        refreshPreview(false);
    }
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

QString NewProjectPresenter::importFilePath() const
{
    return m_importFilePath;
}

void NewProjectPresenter::setImportFilePath(const QString &path)
{
    if (m_importFilePath == path) {
        return;
    }
    m_importFilePath = path;
    emit importFilePathChanged();
    if (m_templateOption == 2) {
        refreshPreview(false);
    }
}

QString NewProjectPresenter::previewTextureDataUrl() const
{
    return m_previewTextureDataUrl;
}

QString NewProjectPresenter::previewFormat() const
{
    return m_previewFormat;
}

QString NewProjectPresenter::previewError() const
{
    return m_previewError;
}

void NewProjectPresenter::refreshPreview(bool forceNicknameImport)
{
    const QString templateId = selectedTemplateId();

    if (templateId == QStringLiteral("import_username") && !forceNicknameImport) {
        return;
    }

    SkinProject project = SkinProject::createBlank(m_projectName.trimmed().isEmpty() ? QStringLiteral("My Skin") : m_projectName,
                                                   m_format,
                                                   m_model);
    setPreviewError(QString());

    if (templateId == QStringLiteral("skinlab_default")) {
        QImage source(QStringLiteral(":/qt/qml/SkinLab/assets/uv/def.png"));
        if (source.isNull()) {
            source = QImage(QStringLiteral("assets/uv/def.png"));
        }
        if (!source.isNull()) {
            QImage templateImage = source.convertToFormat(QImage::Format_RGBA8888);
            if (templateImage.width() != project.textureWidth() || templateImage.height() != project.textureHeight()) {
                templateImage = templateImage.scaled(project.textureWidth(),
                                                     project.textureHeight(),
                                                     Qt::IgnoreAspectRatio,
                                                     Qt::FastTransformation);
            }
            project.texture = SkinTexture::fromImage(templateImage);
            project.ensureLayerStack();
            if (!project.layers.isEmpty()) {
                project.layers[0].texture = SkinTexture::fromImage(templateImage);
                if (project.layers.size() > 1) {
                    project.layers[1].texture = SkinTexture(project.textureWidth(), project.textureHeight());
                }
            }
        } else {
            setPreviewError(QStringLiteral("Failed to load SkinLab default template."));
        }
    } else if (templateId == QStringLiteral("import_file")) {
        if (!m_importFilePath.trimmed().isEmpty()) {
            SkinProject imported;
            const ValidationResult result = ImportService::importPng(m_importFilePath, imported);
            if (result.ok) {
                project = imported;
            } else {
                setPreviewError(result.errors.join("\n"));
            }
        }
    } else if (templateId == QStringLiteral("import_username")) {
        const NicknameImportResult remoteImport = NicknameImportService::importByNickname(m_importUsername);
        if (!remoteImport.ok) {
            setPreviewError(remoteImport.error);
        } else {
            SkinProject imported;
            const ValidationResult result = ImportService::importImage(remoteImport.image, remoteImport.resolvedName, imported);
            if (result.ok) {
                project = imported;
            } else {
                setPreviewError(result.errors.join("\n"));
            }
        }
    }

    setPreviewFromImage(project.compositedImage(), project.format);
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

void NewProjectPresenter::setPreviewFromImage(const QImage &image, SkinFormat format)
{
    const QImage converted = image.convertToFormat(QImage::Format_RGBA8888);
    QByteArray pngBytes;
    QBuffer buffer(&pngBytes);
    buffer.open(QIODevice::WriteOnly);
    converted.save(&buffer, "PNG");
    buffer.close();

    const QString nextTextureDataUrl = QStringLiteral("data:image/png;base64,") + QString::fromLatin1(pngBytes.toBase64());
    const QString nextFormat = skinFormatToString(format);
    if (m_previewTextureDataUrl == nextTextureDataUrl && m_previewFormat == nextFormat) {
        return;
    }
    m_previewTextureDataUrl = nextTextureDataUrl;
    m_previewFormat = nextFormat;
    emit previewChanged();
}

void NewProjectPresenter::setPreviewError(const QString &message)
{
    if (m_previewError == message) {
        return;
    }
    m_previewError = message;
    emit previewChanged();
}

}
