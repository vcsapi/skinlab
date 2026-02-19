#pragma once

#include "PixelPoint.h"
#include "SkinTexture.h"

namespace skinlab {

class EraseOp {
public:
    static void apply(SkinTexture &texture, const PixelPoint &point, int size, int roundingPercent);
};

}
