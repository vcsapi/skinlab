#include "src/app/AppBootstrap.h"
#include "src/app/AppController.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QStringList>

namespace {

struct StartupArgs {
    QString path;
    QString nickname;
};

StartupArgs startupArgsFromCommandLine(const QStringList &args)
{
    StartupArgs result;
    for (int i = 1; i < args.size(); ++i) {
        const QString arg = args.at(i);
        if (arg.startsWith(QStringLiteral("--username="))) {
            result.nickname = arg.mid(QStringLiteral("--username=").size()).trimmed();
            continue;
        }
        if (arg.startsWith(QStringLiteral("--nickname="))) {
            result.nickname = arg.mid(QStringLiteral("--nickname=").size()).trimmed();
            continue;
        }
        if (arg == QStringLiteral("--username")
                || arg == QStringLiteral("--nickname")
                || arg == QStringLiteral("-u")
                || arg == QStringLiteral("-n")) {
            if (i + 1 < args.size()) {
                result.nickname = args.at(i + 1).trimmed();
                ++i;
            }
            continue;
        }
        if (!arg.startsWith('-') && result.path.isEmpty()) {
            result.path = arg.trimmed();
        }
    }
    return result;
}

}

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

    const StartupArgs startup = startupArgsFromCommandLine(app.arguments());
    if (!startup.path.isEmpty()) {
        controller.openPathAtStartup(startup.path);
    } else if (!startup.nickname.isEmpty()) {
        controller.importSkinByNicknameAtStartup(startup.nickname);
    }

    return app.exec();
}
