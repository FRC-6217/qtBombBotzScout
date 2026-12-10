#include "ScoutBackend.h"
#include "qrcodegen.hpp"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUrl>
#include <QUrlQuery>
#include <QUuid>
#include <QDateTime>
#include <QPainter>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QTimer>
#include <algorithm>

QRProvider::QRProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
void QRProvider::setUrl(const QString &url) {
    try {
        const auto qr = qrcodegen::QrCode::encodeText(url.toUtf8().constData(), qrcodegen::QrCode::Ecc::LOW);
        const int border = 4, scale = 8, n = qr.getSize();
        image_ = QImage((n + 2 * border) * scale, (n + 2 * border) * scale, QImage::Format_RGB32);
        image_.fill(Qt::white);
        QPainter painter(&image_);
        painter.setPen(Qt::NoPen);
        painter.setBrush(Qt::black);
        for (int y = 0; y < n; ++y)
            for (int x = 0; x < n; ++x)
                if (qr.getModule(x, y)) painter.drawRect((x + border) * scale, (y + border) * scale, scale, scale);
    } catch (...) { image_ = QImage(); }
}
QImage QRProvider::requestImage(const QString &, QSize *size, const QSize &requestedSize) {
    if (size) *size = image_.size();
    if (requestedSize.isValid()) return image_.scaled(requestedSize, Qt::KeepAspectRatio, Qt::FastTransformation);
    return image_;
}

ScoutBackend::ScoutBackend(QRProvider *provider, QObject *parent) : QObject(parent), provider_(provider) {
    refreshRecords();
    QString cached = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/scouting_config.json";
    if (!loadConfig(cached)) {
        QString external = QCoreApplication::applicationDirPath() + "/scouting_config.json";
        if (!loadConfig(external)) loadConfig(":/qt/qml/BombBotzScout/sample_config.json");
    }
    QTimer::singleShot(0, this, &ScoutBackend::refreshConfiguration);
}
int ScoutBackend::gameId() const { return config_.value("gameId").toInt(); }
QString ScoutBackend::title() const { return QString("%1 %2 | %3").arg(config_.value("gameYear").toString(), config_.value("gameName").toString(), config_.value("eventName").toString()); }
QVariantList ScoutBackend::scouts() const { return config_.value("Scouts").toList(); }
QVariantList ScoutBackend::matches() const { return config_.value("Matches").toList(); }
QVariantList ScoutBackend::teams() const { return config_.value("Teams").toList(); }
QVariantList ScoutBackend::objectives() const {
    auto list = config_.value("Objectives").toList();
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) { return a.toMap().value("sortOrder").toInt() < b.toMap().value("sortOrder").toInt(); });
    return list;
}
QVariantList ScoutBackend::rows() const {
    QVariantList rows;
    QString previousGroup;
    bool first = true;
    for (const auto &v : objectives()) {
        const QVariantMap obj = v.toMap();
        const QString group = obj.value("objectiveGroup").toString().trimmed();
        const bool groupChanged = first || group != previousGroup;
        const bool sameLine = obj.value("sameLineAsPrevious").toString().compare("Y", Qt::CaseInsensitive) == 0;
        if (groupChanged || !sameLine || rows.isEmpty()) {
            rows.append(QVariantMap{{"fields", QVariantList{obj}},
                                    {"objectiveGroup", group},
                                    {"groupStart", groupChanged}});
        } else {
            QVariantMap row = rows.last().toMap();
            QVariantList fields = row.value("fields").toList();
            fields.append(obj);
            row["fields"] = fields;
            rows.last() = row;
        }
        previousGroup = group;
        first = false;
    }
    return rows;
}

QString ScoutBackend::dataDirectory() const { return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/records"; }
QString ScoutBackend::errorText() const { return error_; }
bool ScoutBackend::parseConfigBytes(const QByteArray &bytes, QVariantMap &parsed, QString &errorText) const {
    QJsonParseError parseError;
    QJsonDocument doc = QJsonDocument::fromJson(bytes, &parseError);
    if (parseError.error != QJsonParseError::NoError) { errorText = parseError.errorString(); return false; }
    // Handle both the native array and a JSON string containing serialized JSON.
    if (!doc.isArray() && !doc.isObject()) { errorText = "Expected JSON array or object"; return false; }
    QJsonValue root;
    if (doc.isArray()) {
        if (doc.array().isEmpty()) { errorText = "Empty JSON array"; return false; }
        root = doc.array().first();
        if (root.isString()) {
            QJsonDocument inner = QJsonDocument::fromJson(root.toString().toUtf8(), &parseError);
            if (parseError.error != QJsonParseError::NoError) { errorText = parseError.errorString(); return false; }
            root = inner.isArray() && !inner.array().isEmpty() ? inner.array().first() : QJsonValue(inner.object());
        }
    } else root = doc.object();
    if (!root.isObject()) { errorText = "Game configuration is not an object"; return false; }
    parsed = root.toObject().toVariantMap();
    if (parsed.value("Objectives").toList().isEmpty()) { errorText = "No Objectives in configuration"; return false; }
    return true;
}
bool ScoutBackend::loadConfig(const QString &path) {
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) { error_ = "Cannot open configuration: " + path; return false; }
    QVariantMap parsed;
    QString issue;
    if (!parseConfigBytes(file.readAll(), parsed, issue)) { error_ = issue; return false; }
    config_ = parsed;
    configPath_ = path;
    error_.clear();
    emit configChanged();
    return true;
}
bool ScoutBackend::refreshing() const { return refreshing_; }
QString ScoutBackend::configMessage() const { return configMessage_; }
void ScoutBackend::refreshConfiguration() {
    if (refreshing_) return;
    refreshing_ = true;
    configMessage_ = "Downloading configuration...";
    emit refreshChanged();
    QNetworkRequest request(QUrl("https://bbscout.azurewebsites.net/Reports/exportQtJsonFile.php"));
    request.setRawHeader("Accept", "application/json");
    request.setTransferTimeout(15000);
    auto *reply = network_.get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        QByteArray bytes = reply->readAll();
        QString issue;
        QVariantMap parsed;
        bool valid = reply->error() == QNetworkReply::NoError && parseConfigBytes(bytes, parsed, issue);
        if (valid) {
            QString cache = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/scouting_config.json";
            QDir().mkpath(QFileInfo(cache).absolutePath());
            QSaveFile file(cache);
            if (file.open(QIODevice::WriteOnly) && file.write(bytes) == bytes.size() && file.commit()) {
                config_ = parsed;
                configPath_ = cache;
                configMessage_ = "Configuration updated and cached for offline use.";
                emit configChanged();
            } else configMessage_ = "Download valid, but local cache could not be saved. Previous configuration retained.";
        } else {
            configMessage_ = "Offline or configuration unavailable. Using saved configuration. " + (reply->error() == QNetworkReply::NoError ? issue : reply->errorString());
        }
        refreshing_ = false;
        reply->deleteLater();
        emit refreshChanged();
    });
}
QVariantList ScoutBackend::teamsForMatch(int matchId) const {
    QVariantMap selected;
    for (const auto &v : matches()) if (v.toMap().value("matchId").toInt() == matchId) { selected = v.toMap(); break; }
    QVariantList result;
    const auto teams = config_.value("Teams").toList();
    for (const auto &v : selected.value("Teams").toList()) {
        auto assignment = v.toMap();
        for (const auto &t : teams) {
            auto team = t.toMap();
            if (team.value("teamId").toInt() != assignment.value("teamId").toInt()) continue;
            assignment["teamNumber"] = team.value("teamNumber");
            assignment["teamName"] = team.value("teamName");
            assignment["display"] = QString("%1 | %2 %3").arg(assignment.value("alliancePosition").toString(), team.value("teamNumber").toString(), team.value("teamName").toString());
            result.append(assignment);
            break;
        }
    }
    return result;
}
QVariantList ScoutBackend::matchSlots(int matchId) const {
    QVariantList result;
    const QVariantList scheduled = teamsForMatch(matchId);
    const QVariantList allTeams = teams();

    for (const QString &alliance : {QStringLiteral("R"), QStringLiteral("B")}) {
        for (int position = 1; position <= 3; ++position) {

            QVariantMap slot{
                {"alliance", alliance},
                {"alliancePosition", position},
                {"teamId", 0},
                {"scoutRecordExists", "N"}
            };

            for (const auto &v : scheduled) {
                const auto team = v.toMap();

                QString teamAlliance =
                    team.value("alliance")
                        .toString()
                        .trimmed()
                        .toUpper();

                QString teamPosition =
                    team.value("alliancePosition")
                        .toString()
                        .trimmed()
                        .toUpper();

                QString expectedPosition =
                    alliance + QString::number(position);

                if (teamAlliance == alliance &&
                    teamPosition == expectedPosition) {

                    slot["teamId"] = team.value("teamId");

                    // Copy server scouting status
                    slot["scoutRecordExists"] =
                        team.value("scoutRecordExists", "N");

                    break;
                }
            }

            // Check locally saved scouting records
            for (const auto &v : records_) {
                const auto record = v.toMap();

                if (record.value("matchId").toInt() == matchId &&
                    record.value("alliance").toString().trimmed()
                            .compare(alliance, Qt::CaseInsensitive) == 0 &&
                    record.value("alliancePosition").toInt() == position) {

                    slot["teamId"] = record.value("teamId");
                    slot["savedRecordId"] = record.value("recordId");

                    break;
                }
            }

            // Resolve team number
            for (const auto &v : allTeams) {
                const auto team = v.toMap();

                if (team.value("teamId").toInt() ==
                    slot.value("teamId").toInt()) {

                    slot["teamNumber"] = team.value("teamNumber");
                    break;
                }
            }

            result.append(slot);
        }
    }

    return result;
}

void ScoutBackend::refreshRecords() {
    records_.clear(); QDir dir(dataDirectory());
    for (const auto &name : dir.entryList({"*.json"}, QDir::Files, QDir::Time)) {
        QFile file(dir.filePath(name));
        if (file.open(QIODevice::ReadOnly)) {
            auto doc = QJsonDocument::fromJson(file.readAll());
            if (doc.isObject()) records_.append(doc.object().toVariantMap());
        }
    }
    emit recordsChanged();
}
QVariantList ScoutBackend::savedRecords() const { return records_; }
QVariantMap ScoutBackend::readRecord(const QString &id) const {
    for (const auto &v : records_) if (v.toMap().value("recordId").toString() == id) return v.toMap();
    return {};
}
QVariantMap ScoutBackend::recordById(const QString &id) const { return readRecord(id); }
QVariantMap ScoutBackend::recordForSlot(int matchId, const QString &alliance, int position) const {
    for (const auto &v : records_) {
        const auto record = v.toMap();
        if (record.value("matchId").toInt() == matchId &&
            record.value("alliance").toString().compare(alliance, Qt::CaseInsensitive) == 0 &&
            record.value("alliancePosition").toInt() == position)
            return record;
    }
    return {};
}

QString ScoutBackend::saveRecord(const QVariantMap &record) {
    auto data = record;
    // A scouting slot is uniquely identified by match, alliance, and position.
    // Red 1 and Blue 1 must never overwrite each other.
    const int matchId = data.value("matchId").toInt();
    const int position = data.value("alliancePosition").toInt();
    const QString alliance = data.value("alliance").toString().trimmed().toUpper();
    if (matchId <= 0 || position < 1 || position > 3 ||
        (alliance != "R" && alliance != "B")) {
        error_ = "A match, alliance (Red/Blue), and position (1-3) are required";
        return {};
    }
    data["alliance"] = alliance;
    QString id = data.value("recordId").toString();
    QStringList duplicateIds;
    QVariantMap original;
    for (const auto &entry : records_) {
        const auto existing = entry.toMap();
        const QString existingId = existing.value("recordId").toString();
        if (existing.value("matchId").toInt() == matchId &&
            existing.value("alliancePosition").toInt() == position &&
            existing.value("alliance").toString().trimmed().toUpper() == alliance) {
            if (id.isEmpty()) id = existingId;
            if (existingId == id) original = existing;
            else duplicateIds.append(existingId);
        }
    }
    // Preserve the original UUID when editing a saved record.
    if (id.isEmpty()) id = QUuid::createUuid().toString(QUuid::WithoutBraces);
    if (original.isEmpty()) original = readRecord(id);
    data["recordId"] = id;
    if (!original.isEmpty() && original.contains("createdAt"))
        data["createdAt"] = original.value("createdAt");
    if (!data.contains("createdAt"))
        data["createdAt"] = QDateTime::currentDateTime().toString("M/d/yy hh:mm");
    data["updatedAt"] = QDateTime::currentDateTime().toString("M/d/yy hh:mm");
    if (!QDir().mkpath(dataDirectory())) {
        error_ = "Cannot create record directory";
        return {};
    }
    QSaveFile file(dataDirectory() + "/" + id + ".json");
    if (!file.open(QIODevice::WriteOnly)) {
        error_ = file.errorString();
        return {};
    }
    const QByteArray json = QJsonDocument(QJsonObject::fromVariantMap(data)).toJson(QJsonDocument::Indented);
    if (file.write(json) != json.size() || !file.commit()) {
        error_ = "Cannot save record";
        return {};
    }
    // Clean up older duplicates only after the replacement was saved.
    for (const auto &duplicateId : duplicateIds)
        QFile::remove(dataDirectory() + "/" + duplicateId + ".json");
    refreshRecords();
    error_.clear();
    return id;
}
QString ScoutBackend::makeUrl(const QVariantMap &record) const {
    QUrl url("https://bbscout.azurewebsites.net/upsertScoutRecord.php");
    QUrlQuery q;
    for (const QString &key : {"scoutId", "matchId", "teamId"})
        q.addQueryItem(key, record.value(key).toString());
    QString alliance = record.value("alliance").toString().trimmed().toUpper();
    QString position = record.value("alliancePosition").toString().trimmed().toUpper();
    // Accept older records storing the combined value as R1/B2.
    if (position.size() == 2 && (position.startsWith('R') || position.startsWith('B'))) {
        alliance = position.left(1);
        position = position.mid(1);
    }
    q.addQueryItem("alliancePosition", alliance + position);
    q.addQueryItem("scoutComment", record.value("scoutComment").toString());
    auto values = record.value("values").toMap();
    for (int i = 1; i <= 20; ++i) {
        QString key = QString("value%1").arg(i);
        q.addQueryItem(key, values.contains(key) ? values.value(key).toString() : QString());
    }
    url.setQuery(q);
    return url.toString(QUrl::FullyEncoded);
}
bool ScoutBackend::showQr(const QString &id) {
    auto record = readRecord(id);
    if (record.isEmpty()) { error_ = "Record not found"; return false; }
    lastUrl_ = makeUrl(record);
    provider_->setUrl(lastUrl_);
    qrSource_ = QString("image://scoutqr/current?revision=%1").arg(QDateTime::currentMSecsSinceEpoch());
    emit qrChanged(); return true;
}
bool ScoutBackend::deleteRecord(const QString &id) {
    if (readRecord(id).isEmpty()) return false;
    bool ok = QFile::remove(dataDirectory() + "/" + id + ".json");
    if (ok) refreshRecords();
    return ok;
}
QString ScoutBackend::qrSource() const { return qrSource_; }
QString ScoutBackend::lastUrl() const { return lastUrl_; }

// Deletes only local scouting record JSON files, never the cached configuration.
// Returns number of files deleted, or -1 on a partial failure.
int ScoutBackend::deleteAllRecords() {
    QDir dir(dataDirectory());
    const QStringList names = dir.entryList({"*.json"}, QDir::Files);
    int deleted = 0;
    bool failed = false;
    for (const QString &name : names) {
        if (QFile::remove(dir.filePath(name))) ++deleted;
        else failed = true;
    }
    refreshRecords();
    error_ = failed ? QString("Could not delete every record (%1 deleted)").arg(deleted) : QString();
    return failed ? -1 : deleted;
}
