#pragma once

#include "PixelColor.h"
#include "PixelPoint.h"
#include "SkinTexture.h"

namespace skinlab {

class FillToolOp {
public:
    static void applyContiguous(SkinTexture &texture, const PixelPoint &start, const PixelColor &replacement);
    static void applyReplaceAll(SkinTexture &texture, const PixelColor &target, const PixelColor &replacement);
    static void applyFillRect(SkinTexture &texture, const PixelColor &replacement, int x, int y, int w, int h);
};

}
