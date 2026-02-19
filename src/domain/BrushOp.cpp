#include "BrushOp.h"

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

static PixelColor compositeOver(const PixelColor &source, const PixelColor &destination)
{
    const float srcA = static_cast<float>(qBound(0, source.a, 255)) / 255.0f;
    const float dstA = static_cast<float>(qBound(0, destination.a, 255)) / 255.0f;
    const float outA = srcA + dstA * (1.0f - srcA);
    if (outA <= 0.0f) {
        return {0, 0, 0, 0};
    }

    const float outR = (static_cast<float>(qBound(0, source.r, 255)) * srcA
                        + static_cast<float>(qBound(0, destination.r, 255)) * dstA * (1.0f - srcA))
        / outA;
    const float outG = (static_cast<float>(qBound(0, source.g, 255)) * srcA
                        + static_cast<float>(qBound(0, destination.g, 255)) * dstA * (1.0f - srcA))
        / outA;
    const float outB = (static_cast<float>(qBound(0, source.b, 255)) * srcA
                        + static_cast<float>(qBound(0, destination.b, 255)) * dstA * (1.0f - srcA))
        / outA;

    return {
        qBound(0, qRound(outR), 255),
        qBound(0, qRound(outG), 255),
        qBound(0, qRound(outB), 255),
        qBound(0, qRound(outA * 255.0f), 255)
    };
}

}

void BrushOp::apply(SkinTexture &texture,
                    const PixelPoint &point,
                    int size,
                    int roundingPercent,
                    const PixelColor &color)
{
    const int radius = size < 1 ? 0 : size - 1;
    for (int y = point.y - radius; y <= point.y + radius; ++y) {
        for (int x = point.x - radius; x <= point.x + radius; ++x) {
            if (!shouldApplyAtOffset(x - point.x, y - point.y, radius, roundingPercent)) {
                continue;
            }
            const PixelColor destination = texture.pixel(x, y);
            texture.setPixel(x, y, compositeOver(color, destination));
        }
    }
}

}
