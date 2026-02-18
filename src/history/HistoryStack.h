#pragma once

#include "EditCommand.h"

#include <QVector>

namespace skinlab {

class HistoryStack {
public:
    static constexpr int MaxDoneCommands = 150;

    void clear();
    void push(const EditCommand &command);

    [[nodiscard]] bool canUndo() const;
    [[nodiscard]] bool canRedo() const;
    [[nodiscard]] EditCommand undo();
    [[nodiscard]] EditCommand redo();
    [[nodiscard]] int doneCount() const;
    [[nodiscard]] const EditCommand &doneAt(int index) const;

private:
    QVector<EditCommand> m_done;
    QVector<EditCommand> m_undone;
};

}
