#pragma once

#include "LayerState.h"
#include "PartVisibilityState.h"
#include "SelectionState.h"
#include "ToolState.h"

namespace skinlab {

struct EditorState {
    ToolState tool;
    LayerState layer;
    PartVisibilityState partVisibility;
    SelectionState selection;
    int zoom {8};
    bool showUvGuide {false};
};

}
