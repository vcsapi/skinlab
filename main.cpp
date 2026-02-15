#include "src/app/AppBootstrap.h"
#include "src/app/AppController.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);

    skinlab::AppController controller;
    QQmlApplicationEngine engine;
    skinlab::AppBootstrap::wire(controller, engine);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    engine.loadFromModule("SkinLab", "Main");

    return app.exec();
}
