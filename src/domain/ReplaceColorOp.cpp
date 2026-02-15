#include "ReplaceColorOp.h"

#include <QtMath>

namespace skinlab {

static int distanceSq(const PixelColor &a, const PixelColor &b)
{
    const int dr = a.r - b.r;
    const int dg = a.g - b.g;
    const int db = a.b - b.b;
    const int da = a.a - b.a;
    return dr * dr + dg * dg + db * db + da * da;
}

void ReplaceColorOp::apply(SkinTexture &texture, const PixelColor &target, const PixelColor &replacement, int tolerance)
{
    const int threshold = qMax(0, tolerance);
    const int thresholdSq = threshold * threshold;

    for (int y = 0; y < texture.height(); ++y) {
        for (int x = 0; x < texture.width(); ++x) {
            const PixelColor current = texture.pixel(x, y);
            if (distanceSq(current, target) <= thresholdSq) {
                texture.setPixel(x, y, replacement);
            }
        }
    }
}

}
