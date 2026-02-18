#include "HistoryStack.h"

namespace skinlab {

void HistoryStack::clear()
{
    m_done.clear();
    m_undone.clear();
}

void HistoryStack::push(const EditCommand &command)
{
    m_done.push_back(command);
    while (m_done.size() > MaxDoneCommands) {
        m_done.removeFirst();
    }
    m_undone.clear();
}

bool HistoryStack::canUndo() const
{
    return !m_done.isEmpty();
}

bool HistoryStack::canRedo() const
{
    return !m_undone.isEmpty();
}

EditCommand HistoryStack::undo()
{
    if (m_done.isEmpty()) {
        return {};
    }
    const EditCommand command = m_done.takeLast();
    m_undone.push_back(command);
    return command;
}

EditCommand HistoryStack::redo()
{
    if (m_undone.isEmpty()) {
        return {};
    }
    const EditCommand command = m_undone.takeLast();
    m_done.push_back(command);
    return command;
}

int HistoryStack::doneCount() const
{
    return m_done.size();
}

const EditCommand &HistoryStack::doneAt(int index) const
{
    return m_done.at(index);
}

}
