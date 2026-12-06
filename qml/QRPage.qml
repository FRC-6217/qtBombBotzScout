import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Page {
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14
        Label { text: "Scan to upload"; font.pixelSize: 26; font.bold: true; Layout.alignment: Qt.AlignHCenter }
        Label { text: "The record is saved on this device. Scan the code and open the link to update the web app."; wrapMode: Text.Wrap; Layout.fillWidth: true }
        Image {
            source: scoutBackend.qrSource
            cache: false
            fillMode: Image.PreserveAspectFit
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumHeight: 460
        }
        Label { text: "The QR code can be regenerated from Saved Records at any time."; wrapMode: Text.Wrap; Layout.fillWidth: true }
        Button { text: "Back to scouting"; Layout.alignment: Qt.AlignHCenter; onClicked: stack.pop(null) }
    }
}
