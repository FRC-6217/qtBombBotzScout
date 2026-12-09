import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Page {
    id: root
    signal editRequested(string id)
    signal qrRequested(string id)
    function sortedRecords() {
        let records = Array.from(scoutBackend.savedRecords)
        const match = r => {
            let text = String(r.matchNumber || "")
            let type = text.match(/^([A-Za-z]+)/)
            let nums = text.match(/\d+/g) || []
            return { type: type ? type[1].toUpperCase() : "", nums: nums.map(Number) }
        }
        const pos = r => {
            let a = String(r.alliance || "").toUpperCase()
            let p = String(r.alliancePosition || "").toUpperCase()
            if (/^[RB][123]$/.test(p)) return p
            return a + p
        }
        records.sort((a,b) => {
            let x=match(a), y=match(b)
            // Group by match type; numerical match number descending within each group.
            if (x.type !== y.type) return x.type.localeCompare(y.type)
            for (let i=0; i<Math.max(x.nums.length,y.nums.length); i++) {
                let diff=(y.nums[i] || 0)-(x.nums[i] || 0)
                if (diff) return diff
            }
            let ax=pos(a), bx=pos(b)
            // Red 1-3, then Blue 1-3
            const order = z => (z[0] === "R" ? 0 : 1)*3 + (Number(z[1]) || 0)
            return order(ax)-order(bx)
        })
        return records
    }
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
            model: root.sortedRecords()
            Connections {
                target: scoutBackend
                function onRecordsChanged() { list.model = root.sortedRecords() }
            }
            delegate: Frame {
                id: itemFrame
                required property var modelData
                width: list.width - 6
                ColumnLayout {
                    width: parent.width
                    Label { text: "Match " + itemFrame.modelData.matchNumber + " | Pos " + itemFrame.modelData.alliance + itemFrame.modelData.alliancePosition + " | Team " + itemFrame.modelData.teamNumber +
                                  ", Scout: " + (itemFrame.modelData.scoutName || itemFrame.modelData.scoutId) +
                                  ", Saved: " + itemFrame.modelData.updatedAt; font.pixelSize: 10 }
                    RowLayout {
                        Button { text: "Show QR"; onClicked: root.qrRequested(itemFrame.modelData.recordId); font.pixelSize: 10 }
                        Button { text: "Edit"; onClicked: root.editRequested(itemFrame.modelData.recordId); font.pixelSize: 10 }
                        Button { text: "Delete"; onClicked: confirm.open(); font.pixelSize: 10 }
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
