#pragma once

#include "AppController.h"

#include <QQmlApplicationEngine>

namespace skinlab {

class AppBootstrap {
public:
    static void wire(AppController &controller, QQmlApplicationEngine &engine);
};

}
