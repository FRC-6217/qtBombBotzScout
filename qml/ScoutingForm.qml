import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
ScrollView {
    id: root
    clip: true
    property var values: ({})
    property var objectives: []
    property var rows: []
    signal changed(int sortOrder, int value)
    ColumnLayout {
        width: root.availableWidth - 16
        spacing: 12
        Repeater {
            model: root.rows
            delegate: ColumnLayout {
                id: sectionRow
                required property var modelData
                Layout.fillWidth: true
                spacing: 4
                Label {
                    visible: sectionRow.modelData.groupStart && String(sectionRow.modelData.objectiveGroup).length > 0
                    text: String(sectionRow.modelData.objectiveGroup)
                    font.pixelSize: 21
                    font.bold: true
                    font.underline: true
                    Layout.fillWidth: true
                    topPadding: 14
                    bottomPadding: 5
                }
                RowLayout {
                    id: row
                    Layout.fillWidth: true
                    spacing: 16
                Repeater {
                    model: sectionRow.modelData.fields
                    delegate: Frame {
                        id: field
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignTop
                        ColumnLayout {
                            anchors.fill: parent
                            Label {
                                text: field.modelData.label
                                font.pixelSize: 16
                                font.bold: true
                                wrapMode: Text.Wrap
                                Layout.fillWidth: true
                            }
                            Loader {
                                id: control
                                Layout.fillWidth: true
                                sourceComponent: field.modelData.scoringType === "Integer" ? counter : radio
                                onLoaded: {
                                    let key = "value" + field.modelData.sortOrder
                                    let initial = root.values[key]
                                    if (field.modelData.scoringType === "Integer") {
                                        item.minimum = Number(field.modelData.lowRangeValue ?? 0)
                                        item.maximum = Number(field.modelData.highRangeValue ?? 999)
                                        item.value = initial === undefined ? item.minimum : Number(initial)
                                    } else {
                                        item.options = field.modelData.ObjectivesValues || []
                                        let first = item.options.length ? item.options[0] : {}
                                        item.value = initial === undefined ? Number(first.integerValue ?? first.displayValue ?? 0) : Number(initial)
                                    }
                                }
                            }
                            Connections {
                                target: control.item
                                ignoreUnknownSignals: true
                                function onValueChanged() {
                                    if (control.item && field.modelData.scoringType === "Integer")
                                        root.changed(Number(field.modelData.sortOrder), control.item.value)
                                }
                                function onSelectionChanged(selectedValue) {
                                    root.changed(Number(field.modelData.sortOrder), selectedValue)
                                }
                            }
                        }
                    }
                }
                }
            }
        }
    }
    Component { id: counter; CounterField {} }
    Component { id: radio; RadioField {} }
}
