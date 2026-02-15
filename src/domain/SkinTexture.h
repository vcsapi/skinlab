#pragma once

#include "PixelColor.h"

#include <QByteArray>
#include <QImage>

namespace skinlab {

class SkinTexture {
public:
    SkinTexture() = default;
    SkinTexture(int width, int height);

    [[nodiscard]] int width() const;
    [[nodiscard]] int height() const;
    [[nodiscard]] bool isValid() const;

    [[nodiscard]] PixelColor pixel(int x, int y) const;
    void setPixel(int x, int y, const PixelColor &color);
    void clearPixel(int x, int y);

    [[nodiscard]] QImage toImage() const;
    [[nodiscard]] QByteArray toPngBytes() const;

    static SkinTexture fromImage(const QImage &image);

private:
    QImage m_image;
};

}
