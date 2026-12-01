import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

Item {
    id: root
    property var captureScreen: null
    property var barRef: null
    property var anchorLeftItem: null

    property var player: {
        var arr = Mpris.players.values
        for (var i = arr.length - 1; i >= 0; i--) if (arr[i] && arr[i].isPlaying) return arr[i]
        return arr.length > 0 ? arr[arr.length - 1] : null
    }
    property bool hasMedia: player !== null && (player.trackTitle || "") !== ""
    property bool isPlaying: player && player.isPlaying
    property bool expanded: false
    property real eqTick: 0.0
    property color dynCol: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor) ? "#ffffff" : HibikiState.accentColor

    readonly property real baseX: anchorLeftItem ? (anchorLeftItem.x + anchorLeftItem.width + 8) : 260
    readonly property real compactW: mediaRow.implicitWidth + 22
    visible: hasMedia
    width: hasMedia ? compactW : 0
    height: 32

    Timer {
        interval: 90; running: root.hasMedia && root.isPlaying; repeat: true
        onTriggered: root.eqTick += 0.55
    }

    PanelWindow {
        id: morphWin
        screen: root.captureScreen
        visible: root.hasMedia
        anchors { top: true; left: true; right: true }
        implicitHeight: 240
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        mask: Region { item: morphCard }

        onVisibleChanged: {
            if (visible && HibikiState.refractVersion === 0)
                HibikiState.captureBackdrop()
        }

        // Единая физическая карточка, которая выезжает из бара и трансформируется в большой плеер
        Rectangle {
            id: morphCard
            property real targetW: root.expanded ? 428 : root.compactW
            property real targetH: root.expanded ? 166 : 32
            property real targetX: root.expanded
                ? Math.max(12, Math.min(morphWin.width - 440, root.baseX + (root.compactW - 428) / 2))
                : root.baseX
            property real targetY: root.expanded ? 46 : 5

            x: targetX
            y: targetY
            width: Math.max(32, targetW)
            height: targetH
            radius: root.expanded ? (HibikiState.uiTheme === "m3" ? 22 : 28) : (HibikiState.uiTheme === "m3" ? 10 : 16)
            color: "transparent"
            border.width: root.expanded ? 1.3 : HibikiState.panelBorderWidth
            border.color: root.expanded ? root.dynCol : (miniMa.containsMouse ? Qt.alpha(root.dynCol, 0.65) : Qt.alpha(root.dynCol, 0.35))
            clip: true

            Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.06 } }
            Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.06 } }
            Behavior on radius { NumberAnimation { duration: 340 } }

            IceShaderLayer {
                cornerRadius: morphCard.radius
                intensity: root.expanded ? 0.92 : 0.85
                customBaseColor: root.expanded ? (HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : "#28121722") : HibikiState.glassColor
                topBarOffset: 0
                screenName: root.captureScreen ? root.captureScreen.name : HibikiState.activeOutput
                screenPos: Qt.point(morphCard.x, morphCard.y)
            }
            // 1. Компактный вид внутри бара (плавно растворяется при выезде вниз)
            Item {
                id: miniLayer
                anchors.fill: parent
                opacity: root.expanded ? 0.0 : 1.0
                visible: opacity > 0.02
                Behavior on opacity { NumberAnimation { duration: 200 } }

                MouseArea {
                    id: miniMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: function(m) {
                        if (m.button === Qt.MiddleButton) { if (root.player && root.player.canTogglePlaying) root.player.togglePlaying() }
                        else if (m.button === Qt.RightButton) { HibikiState.controlOpen = !HibikiState.controlOpen }
                        else { root.expanded = true }
                    }
                    onWheel: function(w) {
                        if (!root.barRef) return
                        if (w.angleDelta.y > 0) root.barRef.run(["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", "3%+"])
                        else if (w.angleDelta.y < 0) root.barRef.run(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "3%-"])
                    }
                }

                Row {
                    id: mediaRow; anchors.centerIn: parent; spacing: 8
                    Item {
                        width: 22; height: 22; anchors.verticalCenter: parent.verticalCenter
                        Image { id: pillArt; visible: false; source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""; onStatusChanged: pillArtCvs.requestPaint(); onSourceChanged: pillArtCvs.requestPaint() }
                        Canvas {
                            id: pillArtCvs; anchors.fill: parent
                            onPaint: {
                                var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                                ctx.save(); ctx.beginPath(); ctx.arc(11, 11, 11, 0, Math.PI * 2); ctx.closePath(); ctx.clip()
                                if (pillArt.status === Image.Ready && pillArt.sourceSize.width > 0) {
                                    var iw = pillArt.sourceSize.width; var ih = pillArt.sourceSize.height; var sc = Math.max(width / iw, height / ih)
                                    ctx.drawImage(pillArt, (width - iw * sc) / 2, (height - ih * sc) / 2, iw * sc, ih * sc)
                                } else { ctx.fillStyle = Qt.alpha(root.dynCol, 0.35); ctx.fillRect(0, 0, width, height) }
                                ctx.restore()
                            }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter; width: Math.min(165, implicitWidth)
                        text: root.player ? (root.player.trackTitle || "") : ""; color: "#eef6ff"; font.pixelSize: 11; font.weight: Font.Medium; elide: Text.ElideRight
                    }
                    Row {
                        anchors.verticalCenter: parent.verticalCenter; spacing: 2
                        Repeater {
                            model: [0.0, 2.1, 4.2]
                            delegate: Rectangle {
                                required property real modelData; width: 2.5; radius: 1.5; anchors.verticalCenter: parent.verticalCenter; color: root.dynCol
                                height: root.isPlaying ? (5 + Math.abs(Math.sin(root.eqTick + modelData)) * 9) : 4
                                Behavior on height { NumberAnimation { duration: 85 } }
                            }
                        }
                    }
                }
            }

            // 2. Раскрытый вид One UI 9 (плавно проявляется по мере трансформации карточки)
            Item {
                id: fullLayer
                anchors.fill: parent
                opacity: root.expanded ? 1.0 : 0.0
                visible: opacity > 0.02
                Behavior on opacity { NumberAnimation { duration: 260 } }

                OneUiPlayer {
                    anchors.fill: parent
                    anchors.margins: 4
                    compact: true
                }

                // Верхняя ручка сворачивания обратно в пилюлю в бар
                Rectangle {
                    anchors.top: parent.top; anchors.topMargin: 5; anchors.horizontalCenter: parent.horizontalCenter
                    width: 42; height: 5; radius: 2.5
                    color: foldMa.containsMouse ? "#ddffffff" : "#55ffffff"
                    MouseArea {
                        id: foldMa; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: root.expanded = false
                    }
                }
            }
        }
    }
}
