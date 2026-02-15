#pragma once

#include "EditCommand.h"

#include <QVector>

namespace skinlab {

class HistoryStack {
public:
    void clear();
    void push(const EditCommand &command);

    [[nodiscard]] bool canUndo() const;
    [[nodiscard]] bool canRedo() const;
    [[nodiscard]] EditCommand undo();
    [[nodiscard]] EditCommand redo();

private:
    QVector<EditCommand> m_done;
    QVector<EditCommand> m_undone;
};

}
