#pragma once

#include "PixelPoint.h"

namespace skinlab {

class MirrorMap {
public:
    static PixelPoint horizontal(int width, const PixelPoint &point);
};

}
