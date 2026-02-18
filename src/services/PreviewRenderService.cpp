#include "PreviewRenderService.h"

#include <QPainter>

namespace skinlab {

QImage PreviewRenderService::buildPreview(const SkinProject &project, int width, int height)
{
    QImage image(width, height, QImage::Format_RGBA8888);
    image.fill(QColor("#1f2937"));

    QPainter painter(&image);
    const QImage source = project.hasLayerStack() ? project.compositedImage() : project.texture.toImage();
    const QImage texture = source.scaled(width * 0.8, height * 0.8, Qt::KeepAspectRatio, Qt::FastTransformation);
    const int x = (width - texture.width()) / 2;
    const int y = (height - texture.height()) / 2;
    painter.drawImage(x, y, texture);
    painter.end();

    return image;
}

}
