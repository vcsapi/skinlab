#pragma once

#include "../domain/LayerType.h"

namespace skinlab {

struct LayerState {
    LayerType activeLayer {LayerType::Base};
    bool baseVisible {true};
    bool overlayVisible {true};
    int baseOpacityPercent {100};
    int overlayOpacityPercent {100};
};

}
