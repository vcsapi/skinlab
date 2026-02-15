#include "ThumbnailService.h"

namespace skinlab {

QImage ThumbnailService::build(const SkinProject &project, int maxSize)
{
    return project.texture.toImage().scaled(maxSize, maxSize, Qt::KeepAspectRatio, Qt::FastTransformation);
}

}
