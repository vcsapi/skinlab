#pragma once

#include "../domain/SkinProject.h"
#include "../editor/EditorState.h"
#include "../history/HistoryStack.h"

namespace skinlab {

class ProjectSession {
public:
    SkinProject project;
    EditorState editorState;
    HistoryStack history;
};

}
