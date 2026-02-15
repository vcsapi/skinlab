#pragma once

#include "../domain/SkinProject.h"
#include "../domain/ValidationResult.h"

namespace skinlab {

class AutosaveService {
public:
    static ValidationResult writeSnapshot(const SkinProject &project);
    static bool hasSnapshot();
    static ValidationResult restoreSnapshot(SkinProject &projectOut);
    static void clearSnapshot();
};

}
