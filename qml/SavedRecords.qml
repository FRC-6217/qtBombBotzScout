import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Page {
    id: root
    signal editRequested(string id)
    signal qrRequested(string id)
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        Label { text: "Saved scouting records"; font.pixelSize: 23; font.bold: true }
        Label { text: "Tap a record to display its QR code or edit it."; wrapMode: Text.Wrap }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: scoutBackend.savedRecords
            delegate: Frame {
                id: itemFrame
                required property var modelData
                width: list.width - 6
                ColumnLayout {
                    width: parent.width
                    Label { text: "Match " + itemFrame.modelData.matchNumber + " | Pos " + itemFrame.modelData.alliancePosition + " | Team " + itemFrame.modelData.teamNumber; font.bold: true }
                    Label { text: "Scout: " + (itemFrame.modelData.scoutName || itemFrame.modelData.scoutId) }
                    Label { text: "Saved: " + itemFrame.modelData.updatedAt; font.pixelSize: 12 }
                    RowLayout {
                        Button { text: "Show QR"; onClicked: root.qrRequested(itemFrame.modelData.recordId) }
                        Button { text: "Edit"; onClicked: root.editRequested(itemFrame.modelData.recordId) }
                        Button { text: "Delete"; onClicked: confirm.open() }
                    }
                }
                Dialog {
                    id: confirm
                    title: "Delete saved record?"
                    standardButtons: Dialog.Yes | Dialog.No
                    anchors.centerIn: Overlay.overlay
                    onAccepted: scoutBackend.deleteRecord(itemFrame.modelData.recordId)
                }
            }
        }
    }
}
