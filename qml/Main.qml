import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
ApplicationWindow {
    id: window
    width: 850; height: 850
    visible: true
    title: "Bomb-Botz Scouting"
    property var currentRecord: ({})
    property var scoringValues: ({})
    property var teamChoices: []
    property var allianceChoices: [
        { label: "Blue 1", alliance: "B", alliancePosition: "B1" },
        { label: "Blue 2", alliance: "B", alliancePosition: "B2" },
        { label: "Blue 3", alliance: "B", alliancePosition: "B3" },
        { label: "Red 1", alliance: "R", alliancePosition: "R1" },
        { label: "Red 2", alliance: "R", alliancePosition: "R2" },
        { label: "Red 3", alliance: "R", alliancePosition: "R3" }
    ]
    function openRecord(id) {
        let record = scoutBackend.recordById(id)
        if (!record.recordId) return
        currentRecord = record
        scoringValues = Object.assign({}, record.values || {})
        stack.pop(null)
        stack.push(formPage)
    }
    function openQr(id) {
        if (scoutBackend.showQr(id)) { stack.pop(null); stack.push(qrPage) }
        else errorDialog.text = scoutBackend.errorText(), errorDialog.open()
    }
    Dialog { id: errorDialog; property string text: ""; title: "Error"; modal: true; standardButtons: Dialog.Ok; anchors.centerIn: parent; Label { text: errorDialog.text } }
    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            ToolButton { text: "Home"; onClicked: stack.pop(null) }
            Label { text: scoutBackend.title; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
            ToolButton { text: scoutBackend.refreshing ? "Loading..." : "Refresh"; enabled: !scoutBackend.refreshing; onClicked: scoutBackend.refreshConfiguration() }
            ToolButton { text: "Saved"; onClicked: stack.push(savedPage) }
        }
    }
    StackView { id: stack; anchors.fill: parent; initialItem: homePage }
    Component {
        id: homePage
        Page {
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 20; spacing: 15
                Label { text: "Bomb-Botz Match Scouting"; font.pixelSize: 27; font.bold: true }
                Label { text: scoutBackend.configMessage; Layout.fillWidth: true; wrapMode: Text.Wrap; color: "#555555" }
                Label { text: "Scout" }
                ComboBox {
                    id: scoutBox; Layout.fillWidth: true
                    model: scoutBackend.scouts
                    textRole: "displayName"; valueRole: "scoutId"
                    delegate: ItemDelegate { required property var modelData; width: scoutBox.width; text: modelData.firstName + " " + modelData.lastName }
                    displayText: currentIndex >= 0 ? model[currentIndex].firstName + " " + model[currentIndex].lastName : "Select scout"
                }
                Label { text: "Match" }
                ComboBox {
                    id: matchBox; Layout.fillWidth: true
                    model: scoutBackend.matches
                    textRole: "matchNumber"; valueRole: "matchId"
                    delegate: ItemDelegate { required property var modelData; width: matchBox.width; text: modelData.type + " " + modelData.matchNumber }
                    displayText: currentIndex >= 0 ? model[currentIndex].type + " " + model[currentIndex].matchNumber : "Select match"
                    onCurrentValueChanged: {
                        window.teamChoices = scoutBackend.teamsForMatch(Number(currentValue))
                        if (window.teamChoices.length) {
                            let first = window.teamChoices[0]
                            teamBox.currentIndex = teamBox.indexOfValue(first.teamId)
                            allianceBox.currentIndex = window.allianceChoices.findIndex(
                                x => x.alliance === first.alliance && x.alliancePosition === first.alliancePosition)
                        }
                    }
                }
                Label { text: "Team (select any event team if substitutions occur)" }
                ComboBox {
                    id: teamBox; Layout.fillWidth: true
                    model: scoutBackend.teams
                    textRole: "teamName"; valueRole: "teamId"
                    delegate: ItemDelegate {
                        required property var modelData
                        width: teamBox.width
                        text: modelData.teamNumber + " - " + modelData.teamName
                    }
                    displayText: currentIndex >= 0 ? model[currentIndex].teamNumber + " - " + model[currentIndex].teamName : "Select team"
                    onCurrentValueChanged: {
                        let assignment = window.teamChoices.find(x => x.teamId === Number(currentValue))
                        if (assignment) allianceBox.currentIndex = window.allianceChoices.findIndex(
                            x => x.alliance === assignment.alliance && x.alliancePosition === assignment.alliancePosition)
                    }
                }
                Label { text: "Alliance Position (can be overridden)" }
                ComboBox {
                    id: allianceBox; Layout.fillWidth: true
                    model: window.allianceChoices
                    textRole: "label"
                }
                Button {
                    text: "Start Scouting"; Layout.fillWidth: true; implicitHeight: 60
                    enabled: scoutBox.currentIndex >= 0 && matchBox.currentIndex >= 0 && teamBox.currentIndex >= 0 && allianceBox.currentIndex >= 0
                    onClicked: {
                        let scout = scoutBackend.scouts[scoutBox.currentIndex]
                        let match = scoutBackend.matches[matchBox.currentIndex]
                        let team = scoutBackend.teams[teamBox.currentIndex]
                        let alliancePosition = window.allianceChoices[allianceBox.currentIndex]
                        window.currentRecord = {
                            gameId: 11, scoutId: scout.scoutId,
                            scoutName: scout.firstName + " " + scout.lastName,
                            matchId: match.matchId, matchNumber: match.type + " " + match.matchNumber,
                            teamId: team.teamId, teamNumber: team.teamNumber,
                            alliance: alliancePosition.alliance, alliancePosition: alliancePosition.alliancePosition,
                            scoutComment: ""
                        }
                        window.scoringValues = ({})
                        stack.push(formPage)
                    }
                }
                Button { text: "View Saved Records"; Layout.fillWidth: true; onClicked: stack.push(savedPage) }
                Item { Layout.fillHeight: true }
            }
        }
    }
    Component {
        id: formPage
        Page {
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12; spacing: 8
                Label { text: window.currentRecord.matchNumber + " | Team " + window.currentRecord.teamNumber; font.pixelSize: 23; font.bold: true }
                Label { text: "Scout: " + window.currentRecord.scoutName }
                ScoutingForm {
                    id: form
                    Layout.fillWidth: true; Layout.fillHeight: true
                    values: window.scoringValues
                    objectives: scoutBackend.objectives
                    rows: scoutBackend.rows
                    onChanged: (order, value) => { window.scoringValues["value" + order] = value }
                }
                TextArea {
                    id: comment
                    Layout.fillWidth: true
                    Layout.preferredHeight: 70
                    placeholderText: "Scout comments"
                    wrapMode: TextEdit.Wrap
                    text: window.currentRecord.scoutComment || ""
                }
                Button {
                    text: "Save and Show QR Code"
                    Layout.fillWidth: true; implicitHeight: 58
                    onClicked: {
                        let record = Object.assign({}, window.currentRecord)
                        record.scoutComment = comment.text
                        record.values = Object.assign({}, window.scoringValues)
                        for (let obj of scoutBackend.objectives) {
                            let key = "value" + obj.sortOrder
                            if (record.values[key] === undefined) {
                                if (obj.scoringType === "Integer") record.values[key] = Number(obj.lowRangeValue ?? 0)
                                else {
                                    let first = (obj.ObjectivesValues || [])[0]
                                    record.values[key] = first ? Number(first.integerValue ?? first.displayValue ?? 0) : 0
                                }
                            }
                        }
                        let id = scoutBackend.saveRecord(record)
                        if (!id) { errorDialog.text = scoutBackend.errorText(); errorDialog.open(); return }
                        window.openQr(id)
                    }
                }
            }
        }
    }
    Component { id: savedPage; SavedRecords { onEditRequested: id => window.openRecord(id); onQrRequested: id => window.openQr(id) } }
    Component { id: qrPage; QRPage {} }
}
