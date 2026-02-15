#pragma once

#include <QColor>

namespace skinlab {

struct PixelColor {
    int r {0};
    int g {0};
    int b {0};
    int a {255};

    [[nodiscard]] QColor toQColor() const { return QColor(r, g, b, a); }

    static PixelColor fromQColor(const QColor &color)
    {
        return {color.red(), color.green(), color.blue(), color.alpha()};
    }

    [[nodiscard]] bool operator==(const PixelColor &other) const
    {
        return r == other.r && g == other.g && b == other.b && a == other.a;
    }
};

}
