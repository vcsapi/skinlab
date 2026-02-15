#include "AppBootstrap.h"

#include <QQmlApplicationEngine>
#include <QQmlContext>

namespace skinlab {

void AppBootstrap::wire(AppController &controller, QQmlApplicationEngine &engine)
{
    engine.rootContext()->setContextProperty(QStringLiteral("appController"), &controller);
}

}
