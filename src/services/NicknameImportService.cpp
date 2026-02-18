#include "NicknameImportService.h"

#include <QByteArray>
#include <QEventLoop>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QRegularExpression>
#include <QTimer>
#include <QUrl>

namespace skinlab {

namespace {

struct HttpResult {
    bool ok {false};
    int statusCode {0};
    QByteArray body;
    QString error;
};

static HttpResult httpGet(const QUrl &url, const QByteArray &accept = QByteArray())
{
    QNetworkAccessManager manager;
    QNetworkRequest request(url);
    request.setHeader(QNetworkRequest::UserAgentHeader, QStringLiteral("SkinLab/0.1"));
    if (!accept.isEmpty()) {
        request.setRawHeader("Accept", accept);
    }

    QNetworkReply *reply = manager.get(request);
    QEventLoop loop;
    QTimer timer;
    timer.setSingleShot(true);

    QObject::connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    QObject::connect(&timer, &QTimer::timeout, reply, &QNetworkReply::abort);
    timer.start(10000);
    loop.exec();
    timer.stop();

    HttpResult result;
    result.statusCode = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    result.body = reply->readAll();

    if (reply->error() != QNetworkReply::NoError) {
        if (reply->error() == QNetworkReply::OperationCanceledError) {
            result.error = QStringLiteral("Request timed out while contacting Mojang services.");
        } else {
            result.error = reply->errorString();
        }
        reply->deleteLater();
        return result;
    }

    if (result.statusCode < 200 || result.statusCode >= 300) {
        result.error = QStringLiteral("HTTP %1").arg(result.statusCode);
        reply->deleteLater();
        return result;
    }

    result.ok = true;
    reply->deleteLater();
    return result;
}

static bool parseProfileResponse(const QByteArray &body, QString &uuidOut, QString &nameOut)
{
    QJsonParseError parseError;
    const QJsonDocument document = QJsonDocument::fromJson(body, &parseError);
    if (parseError.error != QJsonParseError::NoError || !document.isObject()) {
        return false;
    }

    const QJsonObject root = document.object();
    uuidOut = root.value(QStringLiteral("id")).toString();
    nameOut = root.value(QStringLiteral("name")).toString();
    return !uuidOut.trimmed().isEmpty();
}

static bool parseSkinUrl(const QByteArray &body, QString &skinUrlOut)
{
    QJsonParseError parseError;
    const QJsonDocument profileDocument = QJsonDocument::fromJson(body, &parseError);
    if (parseError.error != QJsonParseError::NoError || !profileDocument.isObject()) {
        return false;
    }

    const QJsonArray properties = profileDocument.object().value(QStringLiteral("properties")).toArray();
    QString texturePayload;
    for (const QJsonValue &value : properties) {
        const QJsonObject property = value.toObject();
        if (property.value(QStringLiteral("name")).toString() == QStringLiteral("textures")) {
            texturePayload = property.value(QStringLiteral("value")).toString();
            break;
        }
    }

    if (texturePayload.isEmpty()) {
        return false;
    }

    const QByteArray decodedPayload = QByteArray::fromBase64(texturePayload.toUtf8());
    const QJsonDocument textureDocument = QJsonDocument::fromJson(decodedPayload, &parseError);
    if (parseError.error != QJsonParseError::NoError || !textureDocument.isObject()) {
        return false;
    }

    const QJsonObject textures = textureDocument.object().value(QStringLiteral("textures")).toObject();
    const QJsonObject skin = textures.value(QStringLiteral("SKIN")).toObject();
    skinUrlOut = skin.value(QStringLiteral("url")).toString().trimmed();
    return !skinUrlOut.isEmpty();
}

static bool isValidNickname(const QString &nickname)
{
    static const QRegularExpression kPattern(QStringLiteral("^[A-Za-z0-9_]{3,16}$"));
    return kPattern.match(nickname).hasMatch();
}

}

NicknameImportResult NicknameImportService::importByNickname(const QString &nickname)
{
    NicknameImportResult result;
    const QString trimmedNickname = nickname.trimmed();
    if (!isValidNickname(trimmedNickname)) {
        result.error = QStringLiteral("Nickname must be 3-16 characters and contain only letters, numbers, or underscores.");
        return result;
    }

    QString uuid;
    QString resolvedName;
    const QString encodedNickname = QString::fromUtf8(QUrl::toPercentEncoding(trimmedNickname));

    const QUrl primaryLookupUrl(QStringLiteral("https://api.minecraftservices.com/minecraft/profile/lookup/name/%1")
                                    .arg(encodedNickname));
    HttpResult lookup = httpGet(primaryLookupUrl, "application/json");
    if (lookup.ok) {
        if (!parseProfileResponse(lookup.body, uuid, resolvedName)) {
            result.error = QStringLiteral("Failed to parse nickname profile response.");
            return result;
        }
    } else {
        const QUrl fallbackLookupUrl(QStringLiteral("https://api.mojang.com/users/profiles/minecraft/%1")
                                         .arg(encodedNickname));
        const HttpResult fallbackLookup = httpGet(fallbackLookupUrl, "application/json");
        if (!fallbackLookup.ok) {
            if (lookup.statusCode == 404 || fallbackLookup.statusCode == 404) {
                result.error = QStringLiteral("Nickname not found.");
            } else {
                result.error = QStringLiteral("Nickname lookup failed: %1").arg(fallbackLookup.error);
            }
            return result;
        }
        if (!parseProfileResponse(fallbackLookup.body, uuid, resolvedName)) {
            result.error = QStringLiteral("Failed to parse fallback nickname profile response.");
            return result;
        }
    }

    const QUrl sessionProfileUrl(QStringLiteral("https://sessionserver.mojang.com/session/minecraft/profile/%1")
                                     .arg(uuid));
    const HttpResult sessionProfile = httpGet(sessionProfileUrl, "application/json");
    if (!sessionProfile.ok) {
        if (sessionProfile.statusCode == 404) {
            result.error = QStringLiteral("No profile session data found for this nickname.");
        } else {
            result.error = QStringLiteral("Failed to load session profile: %1").arg(sessionProfile.error);
        }
        return result;
    }

    QString skinUrl;
    if (!parseSkinUrl(sessionProfile.body, skinUrl)) {
        result.error = QStringLiteral("No skin texture was found for this nickname.");
        return result;
    }

    const HttpResult skinDownload = httpGet(QUrl(skinUrl), "image/png");
    if (!skinDownload.ok) {
        result.error = QStringLiteral("Failed to download skin texture: %1").arg(skinDownload.error);
        return result;
    }

    QImage image;
    if (!image.loadFromData(skinDownload.body)) {
        result.error = QStringLiteral("Downloaded texture is not a valid PNG image.");
        return result;
    }

    result.ok = true;
    result.image = image;
    result.resolvedName = resolvedName.isEmpty() ? trimmedNickname : resolvedName;
    return result;
}

}
