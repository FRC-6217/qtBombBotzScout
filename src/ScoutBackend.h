#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>
#include <QImage>
#include <QNetworkAccessManager>
#include <QQuickImageProvider>

class QRProvider : public QQuickImageProvider {
public:
    QRProvider();
    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;
    void setUrl(const QString &url);
private:
    QImage image_;
};

class ScoutBackend : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString title READ title NOTIFY configChanged)
    Q_PROPERTY(int gameId READ gameId NOTIFY configChanged)
    Q_PROPERTY(QVariantList scouts READ scouts NOTIFY configChanged)
    Q_PROPERTY(QVariantList matches READ matches NOTIFY configChanged)
    Q_PROPERTY(QVariantList teams READ teams NOTIFY configChanged)
    Q_PROPERTY(QVariantList objectives READ objectives NOTIFY configChanged)
    Q_PROPERTY(QVariantList rows READ rows NOTIFY configChanged)
    Q_PROPERTY(QVariantList savedRecords READ savedRecords NOTIFY recordsChanged)
    Q_PROPERTY(QString qrSource READ qrSource NOTIFY qrChanged)
    Q_PROPERTY(QString lastUrl READ lastUrl NOTIFY qrChanged)
    Q_PROPERTY(bool refreshing READ refreshing NOTIFY refreshChanged)
    Q_PROPERTY(QString configMessage READ configMessage NOTIFY refreshChanged)
public:
    explicit ScoutBackend(QRProvider *provider, QObject *parent = nullptr);
    QString title() const;
    int gameId() const;
    QVariantList scouts() const;
    QVariantList matches() const;
    QVariantList teams() const;
    QVariantList objectives() const;
    QVariantList rows() const;
    QVariantList savedRecords() const;
    QString qrSource() const;
    QString lastUrl() const;
    bool refreshing() const;
    QString configMessage() const;
    Q_INVOKABLE void refreshConfiguration();
    Q_INVOKABLE bool loadConfig(const QString &path);
    Q_INVOKABLE QVariantList teamsForMatch(int matchId) const;
    Q_INVOKABLE QVariantList matchSlots(int matchId) const;
    Q_INVOKABLE QVariantMap recordById(const QString &recordId) const;
    Q_INVOKABLE QVariantMap recordForSlot(int matchId, const QString &alliance, int position) const;
    Q_INVOKABLE QString saveRecord(const QVariantMap &record);
    Q_INVOKABLE bool showQr(const QString &recordId);
    Q_INVOKABLE bool deleteRecord(const QString &recordId);
    Q_INVOKABLE int deleteAllRecords();
    Q_INVOKABLE QString dataDirectory() const;
    Q_INVOKABLE QString errorText() const;
signals:
    void configChanged();
    void recordsChanged();
    void qrChanged();
    void refreshChanged();
private:
    QVariantMap config_;
    QVariantList records_;
    QRProvider *provider_;
    QString qrSource_;
    QString lastUrl_;
    QString error_;
    QString configPath_;
    QNetworkAccessManager network_;
    bool refreshing_ = false;
    QString configMessage_;
    bool parseConfigBytes(const QByteArray &bytes, QVariantMap &parsed, QString &error) const;
    QVariantMap readRecord(const QString &id) const;
    QString makeUrl(const QVariantMap &record) const;
    void refreshRecords();
};
