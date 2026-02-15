#pragma once

#include "PixelColor.h"
#include "SkinTexture.h"

namespace skinlab {

class ReplaceColorOp {
public:
    static void apply(SkinTexture &texture, const PixelColor &target, const PixelColor &replacement, int tolerance);
};

}
