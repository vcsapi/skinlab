#pragma once

#include "../domain/SkinProject.h"

#include <QImage>

namespace skinlab {

class PreviewRenderService {
public:
    static QImage buildPreview(const SkinProject &project, int width = 256, int height = 256);
};

}
