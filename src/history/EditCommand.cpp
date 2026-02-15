#include "EditCommand.h"

namespace skinlab {

EditCommand::EditCommand(const QImage &beforeImage, const QImage &afterImage)
    : m_before(beforeImage)
    , m_after(afterImage)
{
}

const QImage &EditCommand::before() const
{
    return m_before;
}

const QImage &EditCommand::after() const
{
    return m_after;
}

}
