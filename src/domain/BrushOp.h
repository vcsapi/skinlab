#pragma once

#include "PixelColor.h"
#include "PixelPoint.h"
#include "SkinTexture.h"

namespace skinlab {

class BrushOp {
public:
    static void apply(SkinTexture &texture,
                      const PixelPoint &point,
                      int size,
                      int roundingPercent,
                      const PixelColor &color);
};

}
