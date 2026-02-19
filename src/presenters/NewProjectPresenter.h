#pragma once

#include "../domain/SkinFormat.h"
#include "../domain/SkinModelType.h"

#include <QObject>
#include <QImage>

namespace skinlab {

class NewProjectPresenter : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString projectName READ projectName WRITE setProjectName NOTIFY projectNameChanged)
    Q_PROPERTY(int format READ format WRITE setFormat NOTIFY formatChanged)
    Q_PROPERTY(int model READ model WRITE setModel NOTIFY modelChanged)
    Q_PROPERTY(int templateOption READ templateOption WRITE setTemplateOption NOTIFY templateOptionChanged)
    Q_PROPERTY(QString importUsername READ importUsername WRITE setImportUsername NOTIFY importUsernameChanged)
    Q_PROPERTY(QString importFilePath READ importFilePath WRITE setImportFilePath NOTIFY importFilePathChanged)
    Q_PROPERTY(QString previewTextureDataUrl READ previewTextureDataUrl NOTIFY previewChanged)
    Q_PROPERTY(QString previewFormat READ previewFormat NOTIFY previewChanged)
    Q_PROPERTY(QString previewError READ previewError NOTIFY previewChanged)

public:
    explicit NewProjectPresenter(QObject *parent = nullptr);

    [[nodiscard]] QString projectName() const;
    void setProjectName(const QString &name);

    [[nodiscard]] int format() const;
    void setFormat(int format);

    [[nodiscard]] int model() const;
    void setModel(int model);

    [[nodiscard]] SkinFormat selectedFormat() const;
    [[nodiscard]] SkinModelType selectedModel() const;
    [[nodiscard]] int templateOption() const;
    void setTemplateOption(int option);
    [[nodiscard]] QString importUsername() const;
    void setImportUsername(const QString &username);
    [[nodiscard]] QString importFilePath() const;
    void setImportFilePath(const QString &path);
    [[nodiscard]] QString previewTextureDataUrl() const;
    [[nodiscard]] QString previewFormat() const;
    [[nodiscard]] QString previewError() const;
    Q_INVOKABLE void refreshPreview(bool forceNicknameImport = false);
    [[nodiscard]] QString selectedTemplateId() const;

signals:
    void projectNameChanged();
    void formatChanged();
    void modelChanged();
    void templateOptionChanged();
    void importUsernameChanged();
    void importFilePathChanged();
    void previewChanged();

private:
    QString m_projectName {QStringLiteral("My Skin")};
    SkinFormat m_format {SkinFormat::Format64x64};
    SkinModelType m_model {SkinModelType::Steve};
    int m_templateOption {1};
    QString m_importUsername;
    QString m_importFilePath;
    QString m_previewTextureDataUrl;
    QString m_previewFormat {QStringLiteral("64x64")};
    QString m_previewError;

    void setPreviewFromImage(const QImage &image, SkinFormat format);
    void setPreviewError(const QString &message);
};

}
