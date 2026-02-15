#pragma once

#include <QString>

namespace skinlab {

enum class SkinModelType {
    Steve,
    Alex
};

inline QString skinModelToString(SkinModelType model)
{
    return model == SkinModelType::Steve ? QStringLiteral("Steve") : QStringLiteral("Alex");
}

}
