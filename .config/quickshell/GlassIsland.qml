import QtQuick

Rectangle {
    id: root

    property bool hovered: false
    property bool pressed: false
    property real customRadius: height / 2
    property real frost: 0.6
    property var captureScreen: null
    readonly property bool dimmed: HibikiState.controlOpen || HibikiState.notifOpen || HibikiState.settingsOpen

    readonly property bool useShader: HibikiState.uiTheme !== "m3"
    readonly property bool adaptAccent: HibikiState.uiTheme === "ice" || (HibikiState.uiTheme === "liquid" && HibikiState.liquidAdaptColor)
    readonly property color adaptiveGlass: adaptAccent
        ? Qt.tint("#161b26", Qt.alpha(HibikiState.accentColor, 0.24))
        : "#24141820"

    radius: HibikiState.uiTheme === "m3" ? 10 : customRadius
    color: useShader ? "transparent" : (hovered ? Qt.lighter(HibikiState.glassColor, 1.25) : HibikiState.glassColor)
    border.width: HibikiState.panelBorderWidth
    border.color: hovered
        ? (adaptAccent ? Qt.alpha(HibikiState.accentColor, 0.65) : "#ccffffff")
        : (adaptAccent ? Qt.alpha(HibikiState.accentColor, 0.35) : HibikiState.panelBorderColor)
    antialiasing: true
    scale: pressed ? 0.97 : 1.0
    clip: true

    Behavior on color { ColorAnimation { duration: 160 } }
    Behavior on border.color { ColorAnimation { duration: 160 } }
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

    HoverHandler {
        id: barHov
        enabled: root.useShader
    }

    Image {
        id: barBgImg
        visible: false
        cache: true
        asynchronous: false
        source: (root.useShader && HibikiState.refractVersion > 0)
            ? ("file:///tmp/hibiki-refract-" + (root.captureScreen ? root.captureScreen.name : HibikiState.activeOutput) + ".png?v=" + HibikiState.refractVersion)
            : ""
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.useShader
        property point gPos: root.mapToItem(null, 0, 0)
        property color baseColor: root.adaptiveGlass
        property color accentColor: HibikiState.accentColor
        property vector4d winRect: Qt.vector4d(gPos.x, gPos.y, width, height)
        property vector4d screenAndMouse: Qt.vector4d(
            root.captureScreen && root.captureScreen.width > 0 ? root.captureScreen.width : 1920,
            root.captureScreen && root.captureScreen.height > 0 ? root.captureScreen.height : 1080,
            barHov.hovered ? barHov.point.position.x : width * 0.5,
            barHov.hovered ? barHov.point.position.y : height * 0.5
        )
        property vector4d params: Qt.vector4d(
            root.radius,
            HibikiState.uiTheme === "liquid" ? 1.0 : 0.0,
            HibikiState.liquidIntensity,
            HibikiState.liquidAdaptColor ? 1.0 : 0.0
        )
        property vector2d resolution: Qt.vector2d(width, height)
        property real hasBg: barBgImg.sourceSize.width > 0 ? 1.0 : 0.0
        property variant bgTex: barBgImg
        fragmentShader: Qt.resolvedUrl("bar_glass.frag.qsb")
    }
}
