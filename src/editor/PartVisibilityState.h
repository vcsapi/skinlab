#pragma once

#include "../domain/SkinPart.h"

#include <QMap>

namespace skinlab {

struct PartVisibilityState {
    QMap<SkinPart, bool> visible {
        {SkinPart::Head, true}, {SkinPart::Torso, true}, {SkinPart::LeftArm, true},
        {SkinPart::RightArm, true}, {SkinPart::LeftLeg, true}, {SkinPart::RightLeg, true}};
    bool isolateMode {false};
    SkinPart isolatedPart {SkinPart::Head};
};

}
