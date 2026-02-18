#pragma once

#include "../domain/SkinProject.h"
#include "../domain/PixelColor.h"

#include <QString>
#include <QVector>

namespace skinlab {

struct PixelDelta {
    int x {0};
    int y {0};
    PixelColor before;
    PixelColor after;
};

struct LayerStackState {
    QVector<ProjectLayer> layers;
    QString selectedLayerId;
    QString layerStateJson;
};

class EditCommand {
public:
    enum class Kind {
        Invalid,
        Pixels,
        LayerStack,
    };

    EditCommand() = default;
    EditCommand(const QString &layerId, const QVector<PixelDelta> &changes);
    EditCommand(const LayerStackState &before, const LayerStackState &after);

    [[nodiscard]] Kind kind() const;
    [[nodiscard]] bool isPixelCommand() const;
    [[nodiscard]] bool isLayerStackCommand() const;
    [[nodiscard]] const QString &layerId() const;
    [[nodiscard]] const QVector<PixelDelta> &changes() const;
    [[nodiscard]] const LayerStackState &beforeLayerStack() const;
    [[nodiscard]] const LayerStackState &afterLayerStack() const;
    [[nodiscard]] bool isValid() const;

private:
    Kind m_kind {Kind::Invalid};
    QString m_layerId;
    QVector<PixelDelta> m_changes;
    LayerStackState m_beforeLayerStack;
    LayerStackState m_afterLayerStack;
};

}
