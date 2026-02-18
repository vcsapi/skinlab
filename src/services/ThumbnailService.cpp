#include "ThumbnailService.h"

namespace skinlab {

QImage ThumbnailService::build(const SkinProject &project, int maxSize)
{
    const QImage image = project.hasLayerStack() ? project.compositedImage() : project.texture.toImage();
    return image.scaled(maxSize, maxSize, Qt::KeepAspectRatio, Qt::FastTransformation);
}

}
