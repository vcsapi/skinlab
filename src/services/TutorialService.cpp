#include "TutorialService.h"

namespace skinlab {

QStringList TutorialService::steps()
{
    return {
        QStringLiteral("1. Create or import a 64x64 / 64x32 skin."),
        QStringLiteral("2. Paint in 2D canvas or preview panel."),
        QStringLiteral("3. Use undo/redo and mirror for fast iteration."),
        QStringLiteral("4. Export validated PNG when done.")
    };
}

}
