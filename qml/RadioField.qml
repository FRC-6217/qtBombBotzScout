import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: root
    property var options: []
    property int value: 0
    signal selectionChanged(int selectedValue)
    spacing: 4

    ButtonGroup { id: group; exclusive: true }

    // JSON sameLineAsPrevious applies to each ObjectivesValues option.
    // A new row starts at N; Y stays alongside the previous option.
    Repeater {
        model: root.optionRows()
        delegate: Row {
            required property var modelData
            spacing: 14
            Repeater {
                model: parent.modelData
                delegate: Row {
                    required property var modelData

                    spacing: 5

                    property int numericValue:
                        modelData.integerValue !== undefined &&
                        modelData.integerValue !== null
                        ? Number(modelData.integerValue)
                        : Number(modelData.displayValue)

                    Label {
                        text: String(modelData.displayValue)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    RadioButton {
                        text: ""
                        ButtonGroup.group: group

                        checked: root.value === numericValue

                        onClicked: {
                            root.value = numericValue
                            root.selectionChanged(numericValue)
                        }
                    }
                }
            }
        }
    }

    function optionRows() {
        let ordered = Array.from(options || []).sort((a,b) => Number(a.sortOrder) - Number(b.sortOrder))
        let rows = []
        for (let option of ordered) {
            let same = String(option.sameLineAsPrevious || "N").toUpperCase() === "Y"
            if (!same || rows.length === 0) rows.push([])
            rows[rows.length - 1].push(option)
        }
        return rows
    }
}
