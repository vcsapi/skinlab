#include "EraseOp.h"

namespace skinlab {

void EraseOp::apply(SkinTexture &texture, const PixelPoint &point, int size)
{
    const int radius = size < 1 ? 0 : size - 1;
    for (int y = point.y - radius; y <= point.y + radius; ++y) {
        for (int x = point.x - radius; x <= point.x + radius; ++x) {
            texture.clearPixel(x, y);
        }
    }
}

}
