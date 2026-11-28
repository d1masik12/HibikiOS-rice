import QtQuick

Rectangle {
    id: root

    property bool hovered: false
    property bool pressed: false
    property real customRadius: height / 2
    property real frost: 0.6
    // Совместимость с shell.qml, не используется
    property var captureScreen: null
    readonly property bool dimmed: HibikiState.controlOpen || HibikiState.notifOpen || HibikiState.settingsOpen

    radius: HibikiState.uiTheme === "m3" ? 10 : customRadius
    color: hovered ? Qt.lighter(HibikiState.glassColor, 1.25) : HibikiState.glassColor
    border.width: HibikiState.panelBorderWidth
    border.color: hovered ? Qt.alpha(HibikiState.accentColor, 0.55) : HibikiState.panelBorderColor
    antialiasing: true
    scale: pressed ? 0.97 : 1.0
    clip: true

    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on border.color { ColorAnimation { duration: 160 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

    // Тонкий верхний блик
    Rectangle {
        visible: HibikiState.uiTheme === "ice"
        opacity: 1
        Behavior on opacity { NumberAnimation { duration: 200 } }
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(0, root.radius - 1)
        color: "transparent"
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.hovered ? "#40ffffff" : HibikiState.specularTop }
            GradientStop { position: 0.42; color: HibikiState.specularMid }
            GradientStop { position: 1.0; color: "#00000000" }
        }
    }
}
