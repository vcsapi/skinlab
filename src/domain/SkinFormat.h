#pragma once

#include <QString>

namespace skinlab {

enum class SkinFormat {
    Format64x64,
    Format64x32
};

inline QString skinFormatToString(SkinFormat format)
{
    return format == SkinFormat::Format64x64 ? QStringLiteral("64x64") : QStringLiteral("64x32");
}

}
