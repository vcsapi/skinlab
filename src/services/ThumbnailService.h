#pragma once

#include "../domain/SkinProject.h"

#include <QImage>

namespace skinlab {

class ThumbnailService {
public:
    static QImage build(const SkinProject &project, int maxSize = 96);
};

}
