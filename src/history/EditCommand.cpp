#include "EditCommand.h"

namespace skinlab {

EditCommand::EditCommand(const QString &layerId, const QVector<PixelDelta> &changes)
    : m_kind(Kind::Pixels)
    , m_layerId(layerId)
    , m_changes(changes)
{
}

EditCommand::EditCommand(const LayerStackState &before, const LayerStackState &after)
    : m_kind(Kind::LayerStack)
    , m_beforeLayerStack(before)
    , m_afterLayerStack(after)
{
}

EditCommand::Kind EditCommand::kind() const
{
    return m_kind;
}

bool EditCommand::isPixelCommand() const
{
    return m_kind == Kind::Pixels;
}

bool EditCommand::isLayerStackCommand() const
{
    return m_kind == Kind::LayerStack;
}

const QString &EditCommand::layerId() const
{
    return m_layerId;
}

const QVector<PixelDelta> &EditCommand::changes() const
{
    return m_changes;
}

const LayerStackState &EditCommand::beforeLayerStack() const
{
    return m_beforeLayerStack;
}

const LayerStackState &EditCommand::afterLayerStack() const
{
    return m_afterLayerStack;
}

bool EditCommand::isValid() const
{
    if (m_kind == Kind::Pixels) {
        return !m_layerId.isEmpty() && !m_changes.isEmpty();
    }
    if (m_kind == Kind::LayerStack) {
        return !m_beforeLayerStack.layers.isEmpty() && !m_afterLayerStack.layers.isEmpty();
    }
    return false;
}

}
