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
        RowLayout {
            Layout.fillWidth: true
            Label { text: "Saved scouting records"; font.pixelSize: 23; font.bold: true; Layout.fillWidth: true }
            Button {
                text: "Delete All"
                enabled: scoutBackend.savedRecords.length > 0
                onClicked: deleteAllConfirm.open()
            }
        }
        Dialog {
            id: deleteAllConfirm
            title: "Delete all saved scouting records?"
            modal: true
            anchors.centerIn: Overlay.overlay
            standardButtons: Dialog.Yes | Dialog.No
            ColumnLayout {
                Label {
                    text: "This permanently deletes all " + scoutBackend.savedRecords.length +
                          " local scouting records and their QR regeneration data. Continue?"
                    wrapMode: Text.Wrap
                    Layout.preferredWidth: 300
                }
            }
            onAccepted: {
                const count = scoutBackend.deleteAllRecords()
                if (count < 0) deleteError.open()
            }
        }
        Dialog {
            id: deleteError
            title: "Delete incomplete"
            modal: true
            anchors.centerIn: Overlay.overlay
            standardButtons: Dialog.Ok
            Label { text: scoutBackend.errorText(); wrapMode: Text.Wrap }
        }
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
                    Label { text: "Match " + itemFrame.modelData.matchNumber + " | Team " + itemFrame.modelData.teamNumber; font.bold: true }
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
