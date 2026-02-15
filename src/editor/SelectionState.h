#pragma once

namespace skinlab {

struct SelectionState {
    bool hasSelection {false};
    int x {0};
    int y {0};
    int width {0};
    int height {0};
};

}
