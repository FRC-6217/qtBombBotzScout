import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
Column {
    id: root
    property var options: []
    property int value: 0
    signal selectionChanged(int selectedValue)
    spacing: 5
    ButtonGroup { id: group; exclusive: true }
    Repeater {
        model: root.options
        delegate: RadioButton {
            required property var modelData
            text: String(modelData.displayValue)
            ButtonGroup.group: group
            property int numericValue: modelData.integerValue !== undefined && modelData.integerValue !== null
                                       ? Number(modelData.integerValue) : Number(modelData.displayValue)
            checked: root.value === numericValue
            onClicked: {
                root.value = numericValue
                root.selectionChanged(numericValue)
            }
        }
    }
}
