#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "ScoutBackend.h"
int main(int argc, char *argv[]) {
    QGuiApplication app(argc, argv);
    QCoreApplication::setOrganizationName("BombBotz");
    QCoreApplication::setApplicationName("BombBotzScout");
    QQmlApplicationEngine engine;
    auto *provider = new QRProvider;
    engine.addImageProvider("scoutqr", provider);
    ScoutBackend backend(provider);
    engine.rootContext()->setContextProperty("scoutBackend", &backend);
    engine.loadFromModule("BombBotzScout", "Main");
    if (engine.rootObjects().isEmpty()) return -1;
    return app.exec();
}
