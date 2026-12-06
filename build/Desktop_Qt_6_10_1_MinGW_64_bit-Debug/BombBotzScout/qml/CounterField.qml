import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
RowLayout {
    id: root
    property int value: 0
    property int minimum: 0
    property int maximum: 999
    spacing: 10
    onValueChanged: { if (!input.activeFocus) input.text = String(value) }
    Button { text: "−"; font.pixelSize: 25; implicitWidth: 62; implicitHeight: 58
        enabled: root.value > root.minimum
        onClicked: root.value = Math.max(root.minimum, root.value - 1) }
    TextField {
        id: input
        Layout.minimumWidth: 80
        Layout.preferredWidth: 100
        implicitHeight: 58
        font.pixelSize: 24
        horizontalAlignment: TextInput.AlignHCenter
        inputMethodHints: Qt.ImhDigitsOnly
        validator: IntValidator { bottom: root.minimum; top: root.maximum }
        text: "0"
        onEditingFinished: {
            let n = Number(text)
            if (text.trim() === "" || !Number.isInteger(n)) n = root.value
            root.value = Math.max(root.minimum, Math.min(root.maximum, n))
            text = String(root.value)
        }
    }
    Button { text: "+"; font.pixelSize: 25; implicitWidth: 62; implicitHeight: 58
        enabled: root.value < root.maximum
        onClicked: root.value = Math.min(root.maximum, root.value + 1) }
}
