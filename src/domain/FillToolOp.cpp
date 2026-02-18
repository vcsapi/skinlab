#include "FillToolOp.h"

#include <QQueue>

namespace skinlab {

void FillToolOp::applyContiguous(SkinTexture &texture, const PixelPoint &start, const PixelColor &replacement)
{
    const PixelColor target = texture.pixel(start.x, start.y);
    if (target == replacement) {
        return;
    }

    const int width = texture.width();
    const int height = texture.height();
    QVector<bool> visited(width * height, false);
    QQueue<PixelPoint> queue;
    queue.enqueue(start);

    auto markVisited = [width, &visited](int x, int y) {
        visited[y * width + x] = true;
    };
    auto isVisited = [width, &visited](int x, int y) {
        return visited[y * width + x];
    };

    while (!queue.isEmpty()) {
        const PixelPoint p = queue.dequeue();
        if (p.x < 0 || p.y < 0 || p.x >= width || p.y >= height || isVisited(p.x, p.y)) {
            continue;
        }
        markVisited(p.x, p.y);

        if (!(texture.pixel(p.x, p.y) == target)) {
            continue;
        }

        texture.setPixel(p.x, p.y, replacement);
        queue.enqueue({p.x + 1, p.y});
        queue.enqueue({p.x - 1, p.y});
        queue.enqueue({p.x, p.y + 1});
        queue.enqueue({p.x, p.y - 1});
    }
}

void FillToolOp::applyReplaceAll(SkinTexture &texture, const PixelColor &target, const PixelColor &replacement)
{
    for (int y = 0; y < texture.height(); ++y) {
        for (int x = 0; x < texture.width(); ++x) {
            if (texture.pixel(x, y) == target) {
                texture.setPixel(x, y, replacement);
            }
        }
    }
}

void FillToolOp::applyFillRect(SkinTexture &texture,
                               const PixelColor &replacement,
                               int x,
                               int y,
                               int w,
                               int h)
{
    const int minX = qMax(0, x);
    const int minY = qMax(0, y);
    const int maxX = qMin(texture.width(), x + w);
    const int maxY = qMin(texture.height(), y + h);
    if (minX >= maxX || minY >= maxY) {
        return;
    }

    for (int py = minY; py < maxY; ++py) {
        for (int px = minX; px < maxX; ++px) {
            texture.setPixel(px, py, replacement);
        }
    }
}

}
