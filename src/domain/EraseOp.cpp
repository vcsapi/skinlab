#include "EraseOp.h"

#include <cmath>
#include <QtGlobal>

namespace skinlab {

namespace {

static bool shouldApplyAtOffset(int dx, int dy, int radius, int roundingPercent)
{
    if (radius <= 0) {
        return true;
    }

    const int clampedRounding = qBound(0, roundingPercent, 100);
    if (clampedRounding <= 0) {
        return true;
    }
    if (clampedRounding >= 100) {
        return (dx * dx + dy * dy) <= (radius * radius);
    }

    const float radiusF = static_cast<float>(radius);
    const float squareDistance = static_cast<float>(qMax(std::abs(dx), std::abs(dy))) / radiusF;
    const float circleDistance = std::sqrt(static_cast<float>(dx * dx + dy * dy)) / radiusF;
    const float t = static_cast<float>(clampedRounding) / 100.0f;
    return ((1.0f - t) * squareDistance + t * circleDistance) <= 1.0f;
}

}

void EraseOp::apply(SkinTexture &texture, const PixelPoint &point, int size, int roundingPercent)
{
    const int radius = size < 1 ? 0 : size - 1;
    for (int y = point.y - radius; y <= point.y + radius; ++y) {
        for (int x = point.x - radius; x <= point.x + radius; ++x) {
            if (!shouldApplyAtOffset(x - point.x, y - point.y, radius, roundingPercent)) {
                continue;
            }
            texture.clearPixel(x, y);
        }
    }
}

}
