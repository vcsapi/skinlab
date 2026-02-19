#pragma once

#include <QString>

namespace skinlab {

enum class ToolKind {
    Brush,
    Eraser,
    Fill,
    Eyedropper,
    ReplaceColor,
    Selection,
    Move
};

inline QString toolKindToString(ToolKind tool)
{
    switch (tool) {
    case ToolKind::Brush:
        return QStringLiteral("Brush");
    case ToolKind::Eraser:
        return QStringLiteral("Eraser");
    case ToolKind::Fill:
        return QStringLiteral("Fill");
    case ToolKind::Eyedropper:
        return QStringLiteral("Eyedropper");
    case ToolKind::ReplaceColor:
        return QStringLiteral("Replace Color");
    case ToolKind::Selection:
        return QStringLiteral("Selection");
    case ToolKind::Move:
        return QStringLiteral("Move");
    }
    return QStringLiteral("Brush");
}

struct ToolState {
    ToolKind activeTool {ToolKind::Brush};
    int brushSize {1};
    int brushOpacityPercent {100};
    int brushRoundingPercent {0};
    int tolerance {30};
    bool mirrorEnabled {false};
    bool mirrorLimbPairs {false};
    bool fillContiguous {true};
};

}
