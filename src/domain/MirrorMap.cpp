#include "MirrorMap.h"

namespace skinlab {

PixelPoint MirrorMap::horizontal(int width, const PixelPoint &point)
{
    return {width - 1 - point.x, point.y};
}

}
