import QtQuick

Item {
    id: root
    anchors.fill: parent
    z: 0
    visible: parent ? parent.visible : false

    property real cornerRadius: 24
    property real intensity: 1.0
    property color customBaseColor: "transparent"
    property real topBarOffset: 42
    property string screenName: "DP-1"
    property point screenPos: Qt.point((root.parent ? root.parent.x : 0), (root.parent ? root.parent.y : 0) + topBarOffset)
    property real liquidTime: 0.0

    HoverHandler {
        id: hov
        enabled: root.visible && HibikiState.uiTheme === "liquid"
    }

    Timer {
        interval: 33
        running: root.visible && HibikiState.uiTheme === "liquid"
        repeat: true
        onTriggered: root.liquidTime += 0.033
    }

    Image {
        id: bgImg
        visible: false
        cache: true
        asynchronous: false
        source: (root.visible && HibikiState.refractVersion > 0)
            ? ("file:///tmp/hibiki-refract-" + root.screenName + ".png?v=" + HibikiState.refractVersion)
            : ""
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.visible && HibikiState.uiTheme === "ice"
        property real cornerRadius: root.cornerRadius
        property real intensity: root.intensity
        property color baseColor: HibikiState.glassColor
        property color accentColor: HibikiState.accentColor
        property color accentAlt: HibikiState.accentAltColor
        property vector2d resolution: Qt.vector2d(width, height)
        property vector4d winRect: Qt.vector4d(root.screenPos.x, root.screenPos.y, width, height)
        property vector2d screenSize: Qt.vector2d((root.parent && root.parent.parent && root.parent.parent.width > 0) ? root.parent.parent.width : 1920, (root.parent && root.parent.parent && root.parent.parent.height > 0) ? root.parent.parent.height : 1080)
        property real hasBg: bgImg.sourceSize.width > 0 ? 1.0 : 0.0
        property variant bgTex: bgImg
        fragmentShader: Qt.resolvedUrl("ice_frost.frag.qsb")
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.visible && HibikiState.uiTheme === "m3"
        property real cornerRadius: root.cornerRadius
        property color baseColor: HibikiState.glassColor
        property vector2d resolution: Qt.vector2d(width, height)
        property vector4d winRect: Qt.vector4d(root.screenPos.x, root.screenPos.y, width, height)
        property vector2d screenSize: Qt.vector2d((root.parent && root.parent.parent && root.parent.parent.width > 0) ? root.parent.parent.width : 1920, (root.parent && root.parent.parent && root.parent.parent.height > 0) ? root.parent.parent.height : 1080)
        property real hasBg: bgImg.sourceSize.width > 0 ? 1.0 : 0.0
        property variant bgTex: bgImg
        fragmentShader: Qt.resolvedUrl("m3_blur.frag.qsb")
    }

    ShaderEffect {
        anchors.fill: parent
        visible: root.visible && HibikiState.uiTheme === "liquid"
        property color baseColor: HibikiState.glassColor
        property color accentColor: HibikiState.accentColor
        property vector4d winRect: Qt.vector4d(root.screenPos.x, root.screenPos.y, width, height)
        property vector4d screenAndMouse: Qt.vector4d(
            (root.parent && root.parent.parent && root.parent.parent.width > 0) ? root.parent.parent.width : 1920,
            (root.parent && root.parent.parent && root.parent.parent.height > 0) ? root.parent.parent.height : 1080,
            hov.hovered ? hov.point.position.x : width * 0.5,
            hov.hovered ? hov.point.position.y : height * 0.5
        )
        property vector4d params: Qt.vector4d(
            root.cornerRadius,
            root.liquidTime,
            HibikiState.liquidIntensity,
            HibikiState.liquidAdaptColor ? 1.0 : 0.0
        )
        property vector2d resolution: Qt.vector2d(width, height)
        property real hasBg: bgImg.sourceSize.width > 0 ? 1.0 : 0.0
        property variant bgTex: bgImg
        fragmentShader: Qt.resolvedUrl("liquid_glass.frag.qsb")
    }
}
