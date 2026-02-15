#include "SkinTexture.h"

#include <QBuffer>

namespace skinlab {

SkinTexture::SkinTexture(int width, int height)
    : m_image(width, height, QImage::Format_RGBA8888)
{
    m_image.fill(Qt::transparent);
}

int SkinTexture::width() const
{
    return m_image.width();
}

int SkinTexture::height() const
{
    return m_image.height();
}

bool SkinTexture::isValid() const
{
    return !m_image.isNull();
}

PixelColor SkinTexture::pixel(int x, int y) const
{
    if (x < 0 || y < 0 || x >= m_image.width() || y >= m_image.height()) {
        return {};
    }
    return PixelColor::fromQColor(m_image.pixelColor(x, y));
}

void SkinTexture::setPixel(int x, int y, const PixelColor &color)
{
    if (x < 0 || y < 0 || x >= m_image.width() || y >= m_image.height()) {
        return;
    }
    m_image.setPixelColor(x, y, color.toQColor());
}

void SkinTexture::clearPixel(int x, int y)
{
    setPixel(x, y, {0, 0, 0, 0});
}

QImage SkinTexture::toImage() const
{
    return m_image;
}

QByteArray SkinTexture::toPngBytes() const
{
    QByteArray bytes;
    QBuffer buffer(&bytes);
    buffer.open(QIODevice::WriteOnly);
    m_image.save(&buffer, "PNG");
    return bytes;
}

SkinTexture SkinTexture::fromImage(const QImage &image)
{
    SkinTexture texture;
    texture.m_image = image.convertToFormat(QImage::Format_RGBA8888);
    return texture;
}

}
