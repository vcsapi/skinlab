#include "BrushOp.h"

namespace skinlab {

void BrushOp::apply(SkinTexture &texture, const PixelPoint &point, int size, const PixelColor &color)
{
    const int radius = size < 1 ? 0 : size - 1;
    for (int y = point.y - radius; y <= point.y + radius; ++y) {
        for (int x = point.x - radius; x <= point.x + radius; ++x) {
            texture.setPixel(x, y, color);
        }
    }
}

}
