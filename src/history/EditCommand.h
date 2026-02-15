#pragma once

#include <QImage>

namespace skinlab {

class EditCommand {
public:
    EditCommand() = default;
    EditCommand(const QImage &before, const QImage &after);

    [[nodiscard]] const QImage &before() const;
    [[nodiscard]] const QImage &after() const;

private:
    QImage m_before;
    QImage m_after;
};

}
