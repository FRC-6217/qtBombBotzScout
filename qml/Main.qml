import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 900
    height: 850
    visible: true
    title: "Bomb-Botz Scouting"
    property int lastScoutId: -1
    property string selectedPositionFilter: ""
    property var currentRecord: ({})
    property var scoringValues: ({})
    property var allianceChoices: [
        { label: "Red 1", alliance: "R", position: 1 },
        { label: "Red 2", alliance: "R", position: 2 },
        { label: "Red 3", alliance: "R", position: 3 },
        { label: "Blue 1", alliance: "B", position: 1 },
        { label: "Blue 2", alliance: "B", position: 2 },
        { label: "Blue 3", alliance: "B", position: 3 }
    ]

    function teamInfo(teamId) {
        for (let t of scoutBackend.teams)
            if (Number(t.teamId) === Number(teamId)) return t
        return { teamId: teamId, teamNumber: "?", teamName: "Unknown team" }
    }
    function matchInfo(matchId) {
        for (let m of scoutBackend.matches)
            if (Number(m.matchId) === Number(matchId)) return m
        return { matchId: matchId, type: "Match", matchNumber: "?" }
    }
    function openSlot(match, assignment) {
        let existing = scoutBackend.recordForSlot(Number(match.matchId),
                                                   assignment.alliance, Number(assignment.alliancePosition))
        let team = teamInfo(assignment.teamId)
        currentRecord = existing.recordId ? Object.assign({}, existing) : {
            gameId: scoutBackend.gameId,
            scoutId: 0,
            scoutName: "",
            matchId: match.matchId,
            matchNumber: match.type + " " + match.matchNumber,
            teamId: team.teamId,
            teamNumber: team.teamNumber,
            alliance: assignment.alliance,
            alliancePosition: assignment.alliancePosition,
            scoutComment: ""
        }
        if (!existing.recordId && lastScoutId > 0) {
            currentRecord.scoutId = lastScoutId
        }
        scoringValues = Object.assign({}, existing.values || {})
        stack.push(formPage)
    }
    function openRecord(id) {
        let existing = scoutBackend.recordById(id)
        if (!existing.recordId) return
        currentRecord = Object.assign({}, existing)
        scoringValues = Object.assign({}, existing.values || {})
        stack.pop(null)
        stack.push(formPage)
    }
    function openQr(id) {
        if (scoutBackend.showQr(id)) {
            stack.pop(null)
            stack.push(qrPage)
        } else {
            errorDialog.message = scoutBackend.errorText()
            errorDialog.open()
        }
    }
    Dialog {
        id: errorDialog
        property string message: ""
        title: "Error"
        modal: true
        standardButtons: Dialog.Ok
        anchors.centerIn: parent
        Label { text: errorDialog.message; wrapMode: Text.Wrap }
    }
    Dialog {
        id: startupPositionDialog
        title: "Which robot position are you scouting?"
        modal: true
        closePolicy: Popup.NoAutoClose
        anchors.centerIn: Overlay.overlay
        width: Math.min(window.width - 32, 430)
        ColumnLayout {
            width: parent.width
            spacing: 12
            Label { text: "Choose one position, or show all robots."; wrapMode: Text.Wrap; Layout.fillWidth: true }
            ComboBox {
                id: startupPositionBox
                Layout.fillWidth: true
                model: window.allianceChoices
                textRole: "label"
                currentIndex: 0
            }
            RowLayout {
                Layout.fillWidth: true
                Button {
                    text: "Show All"
                    Layout.fillWidth: true
                    onClicked: { window.selectedPositionFilter = ""; startupPositionDialog.close() }
                }
                Button {
                    text: "Use Position"
                    Layout.fillWidth: true
                    onClicked: {
                        let choice = window.allianceChoices[startupPositionBox.currentIndex]
                        window.selectedPositionFilter = choice.alliance + choice.position
                        startupPositionDialog.close()
                    }
                }
            }
        }
    }
    Component.onCompleted: Qt.callLater(function() { startupPositionDialog.open() })
    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            ToolButton { text: "Matches"; onClicked: stack.pop(null) }
            Label { text: scoutBackend.title; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
            ToolButton {
                text: scoutBackend.refreshing ? "Loading..." : "Refresh"
                enabled: !scoutBackend.refreshing
                onClicked: scoutBackend.refreshConfiguration()
            }
            ToolButton {
                text: window.selectedPositionFilter === "" ? "All Positions" : window.selectedPositionFilter
                onClicked: startupPositionDialog.open()
            }
            ToolButton { text: "Saved"; onClicked: stack.push(savedPage) }
        }
    }
    StackView { id: stack; anchors.fill: parent; initialItem: matchListPage }

    Component {
        id: matchListPage
        Page {
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                Label { text: "Match Schedule"; font.pixelSize: 27; font.bold: true }
                Label {
                    text: scoutBackend.configMessage
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: "#555555"
                }
                Label {
                    text: "Select a robot to open its scouting form. Each button represents one alliance position."
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
                ListView {
                    id: matchList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: scoutBackend.matches
                    delegate: Frame {
                        id: matchFrame
                        required property var modelData
                        width: matchList.width - 8
                        property var allSlots: []
                        function reloadSlots() {
                            // Explicit refresh is needed because calling an invokable C++
                            // function inside a QML binding does not expose its data dependencies.
                            allSlots = scoutBackend.matchSlots(Number(modelData.matchId))
                        }
                        Component.onCompleted: reloadSlots()
                        Connections {
                            target: scoutBackend
                            function onConfigChanged() { matchFrame.reloadSlots() }
                            function onRecordsChanged() { matchFrame.reloadSlots() }
                        }
                        ColumnLayout {
                            width: parent.width
                            spacing: 7
                            Label {
                                text: matchFrame.modelData.type + " " + matchFrame.modelData.matchNumber +
                                      "   |   " + matchFrame.modelData.dateTime
                                font.pixelSize: 14
                                font.bold: true
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }
                            Flow {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.ceil((window.selectedPositionFilter === "" ? 6 : 1) /
                                      Math.max(1, Math.floor((matchList.width - 45) / 133))) * 58
                                spacing: 8
                                Repeater {
                                    model: matchFrame.allSlots.filter(function(slot) {
                                        return window.selectedPositionFilter === "" ||
                                            (String(slot.alliance).toUpperCase() +
                                             String(slot.alliancePosition).replace(/^[RB]/i, "")) === window.selectedPositionFilter
                                    })
                                    delegate: Column {
                                        required property var modelData

                                        width: 125
                                        spacing: 2

                                        Button {
                                            id: scoutButton

                                            property var slot: parent.modelData

                                            width: 125
                                            height: 38

                                            text: slot.alliance + slot.alliancePosition +
                                                  (Number(slot.teamId)
                                                      ? "  |  " + slot.teamNumber
                                                      : "  |  Select team")

                                            property bool hasSaved:
                                                Boolean(slot.savedRecordId) ||
                                                scoutBackend.savedRecords.some(r =>
                                                    Number(r.matchId) === Number(matchFrame.modelData.matchId) &&
                                                    String(r.alliance || "").toUpperCase() ===
                                                        String(slot.alliance).toUpperCase() &&
                                                    String(r.alliancePosition).replace(/^[RB]/i, "") ===
                                                        String(slot.alliancePosition).replace(/^[RB]/i, "")
                                                )

                                            highlighted: hasSaved
                                            font.bold: hasSaved

                                            onClicked: {
                                                if (slot.savedRecordId)
                                                    window.openRecord(slot.savedRecordId)
                                                else
                                                    window.openSlot(matchFrame.modelData, slot)
                                            }
                                        }

                                        Label {
                                            width: parent.width
                                            text: "Scouted Already"
                                            font.pixelSize: 10
                                            color: "#666666"
                                            horizontalAlignment: Text.AlignHCenter

                                            visible: String(parent.modelData.scoutRecordExists || "")
                                                         .toUpperCase() === "Y"
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: formPage
        Page {
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                Label { text: "Robot Scouting"; font.pixelSize: 25; font.bold: true }
                GridLayout {
                    Layout.fillWidth: true
                    columns: width < 620 ? 1 : 2
                    columnSpacing: 12
                    rowSpacing: 6
                    ColumnLayout {
                        Layout.fillWidth: true
                        Label { text: "Scout" }
                        ComboBox {
                            id: scoutBox
                            Layout.fillWidth: true
                            model: scoutBackend.scouts
                            textRole: "firstName"
                            displayText: currentIndex >= 0 ? model[currentIndex].firstName + " " + model[currentIndex].lastName : "Select scout"
                            delegate: ItemDelegate {
                                required property var modelData
                                width: scoutBox.width
                                text: modelData.firstName + " " + modelData.lastName
                            }
                            function syncSelection() {
                                let desired = Number(window.currentRecord.scoutId > 0 ? window.currentRecord.scoutId : window.lastScoutId)
                                currentIndex = -1
                                for (let i = 0; i < scoutBackend.scouts.length; ++i) {
                                    if (Number(scoutBackend.scouts[i].scoutId) === desired) {
                                        currentIndex = i
                                        break
                                    }
                                }
                            }
                            Component.onCompleted: Qt.callLater(syncSelection)
                            onModelChanged: Qt.callLater(syncSelection)
                            onActivated: (index) => {
                                window.lastScoutId = Number(scoutBackend.scouts[index].scoutId)
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Label { text: "Match" }
                        ComboBox {
                            id: matchBox
                            Layout.fillWidth: true
                            model: scoutBackend.matches
                            displayText: currentIndex >= 0 ? model[currentIndex].type + " " + model[currentIndex].matchNumber : "Select match"
                            delegate: ItemDelegate {
                                required property var modelData
                                width: matchBox.width
                                text: modelData.type + " " + modelData.matchNumber
                            }
                            Component.onCompleted: {
                                currentIndex = -1
                                for (let i = 0; i < scoutBackend.matches.length; i++)
                                    if (Number(scoutBackend.matches[i].matchId) === Number(window.currentRecord.matchId)) {
                                        currentIndex = i
                                        break
                                    }
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Label { text: "Team (substitutions allowed)" }
                        ComboBox {
                            id: teamBox
                            Layout.fillWidth: true
                            model: scoutBackend.teams
                            displayText: currentIndex >= 0 ? model[currentIndex].teamNumber + " - " + model[currentIndex].teamName : "Select team"
                            delegate: ItemDelegate {
                                required property var modelData
                                width: teamBox.width
                                text: modelData.teamNumber + " - " + modelData.teamName
                            }
                            Component.onCompleted: {
                                currentIndex = -1
                                for (let i = 0; i < scoutBackend.teams.length; i++)
                                    if (Number(scoutBackend.teams[i].teamId) === Number(window.currentRecord.teamId)) {
                                        currentIndex = i
                                        break
                                    }
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Label { text: "Alliance Position" }
                        ComboBox {
                            id: allianceBox
                            Layout.fillWidth: true
                            model: window.allianceChoices
                            textRole: "label"
                            function syncSelection() {
                                currentIndex = window.allianceChoices.findIndex(x =>
                                    x.alliance === String(window.currentRecord.alliance || "").trim().toUpperCase() &&
                                    Number(x.position) === Number(window.currentRecord.alliancePosition))
                            }
                            Component.onCompleted: Qt.callLater(syncSelection)
                            onModelChanged: Qt.callLater(syncSelection)
                        }
                    }
                }
                ScoutingForm {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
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
                    Layout.fillWidth: true
                    implicitHeight: 58
                    enabled: scoutBox.currentIndex >= 0 && matchBox.currentIndex >= 0 &&
                             teamBox.currentIndex >= 0 && allianceBox.currentIndex >= 0
                    onClicked: {
                        let scout = scoutBackend.scouts[scoutBox.currentIndex]
                        let match = scoutBackend.matches[matchBox.currentIndex]
                        let team = scoutBackend.teams[teamBox.currentIndex]
                        let position = window.allianceChoices[allianceBox.currentIndex]
                        let record = Object.assign({}, window.currentRecord)
                        window.lastScoutId = Number(scout.scoutId)
                        record.scoutId = scout.scoutId
                        record.scoutName = scout.firstName + " " + scout.lastName
                        record.matchId = match.matchId
                        record.matchNumber = match.type + " " + match.matchNumber
                        record.teamId = team.teamId
                        record.teamNumber = team.teamNumber
                        record.alliance = position.alliance
                        record.alliancePosition = position.position
                        record.scoutComment = comment.text
                        record.values = Object.assign({}, window.scoringValues)
                        for (let obj of scoutBackend.objectives) {
                            let key = "value" + obj.sortOrder
                            if (record.values[key] === undefined) {
                                if (obj.scoringType === "Integer")
                                    record.values[key] = Number(obj.lowRangeValue ?? 0)
                                else {
                                    let first = (obj.ObjectivesValues || [])[0]
                                    record.values[key] = first ? Number(first.integerValue ?? first.displayValue ?? 0) : 0
                                }
                            }
                        }
                        let id = scoutBackend.saveRecord(record)
                        if (!id) {
                            errorDialog.message = scoutBackend.errorText()
                            errorDialog.open()
                            return
                        }
                        window.openQr(id)
                    }
                }
            }
        }
    }
    Component {
        id: savedPage
        SavedRecords {
            onEditRequested: id => window.openRecord(id)
            onQrRequested: id => window.openQr(id)
        }
    }
    Component { id: qrPage; QRPage {} }
}
