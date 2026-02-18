#pragma once

#include <QImage>
#include <QString>

namespace skinlab {

struct NicknameImportResult {
    bool ok {false};
    QString error;
    QImage image;
    QString resolvedName;
};

class NicknameImportService {
public:
    static NicknameImportResult importByNickname(const QString &nickname);
};

}
