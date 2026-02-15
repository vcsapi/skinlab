#pragma once

#include <QString>
#include <QStringList>

namespace skinlab {

struct ValidationResult {
    bool ok {true};
    QStringList errors;

    static ValidationResult success() { return {}; }

    static ValidationResult failure(const QString &error)
    {
        ValidationResult result;
        result.ok = false;
        result.errors = {error};
        return result;
    }
};

}
