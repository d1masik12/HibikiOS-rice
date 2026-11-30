import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Rectangle {
    id: root
    property bool compact: false
    property bool showLyricsBtn: false
    property var player: Mpris.players.values.length > 0 ? Mpris.players.values.slice().pop() : null
    property real trackPos: player ? player.position : 0
    property real trackLen: player ? player.length : 0
    property real wavePhase: 0
    property bool isPlaying: player && player.isPlaying
    property real animAmp: isPlaying ? 1.0 : 0.0

    Behavior on animAmp { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }
    onAnimAmpChanged: waveCvs.requestPaint()

    radius: HibikiState.uiTheme === "m3" ? 22 : 20
    color: "#11151e"
    border.width: 1
    border.color: HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.30) : "#66ffffff"
    clip: true

    function fmtTime(sec) {
        if (!sec || sec < 0) return "0:00"
        var m = Math.floor(sec / 60)
        var s = Math.floor(sec % 60)
        return m + ":" + (s < 10 ? "0" : "") + s
    }

    function rgbaStr(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + a + ")"
    }

    Timer {
        interval: 40
        running: root.visible && (root.isPlaying || root.animAmp > 0.05)
        repeat: true
        onTriggered: {
            if (root.isPlaying) root.wavePhase += 0.14
            if (root.player) { root.trackPos = root.player.position; root.trackLen = root.player.length }
            waveCvs.requestPaint()
        }
    }

    onTrackPosChanged: waveCvs.requestPaint()
    onTrackLenChanged: waveCvs.requestPaint()
    onWidthChanged: { bgCvs.requestPaint(); waveCvs.requestPaint() }
    onHeightChanged: { bgCvs.requestPaint(); waveCvs.requestPaint() }

    Connections {
        target: HibikiState
        function onAccentColorChanged() { waveCvs.requestPaint() }
        function onAccentAltColorChanged() { waveCvs.requestPaint() }
    }

    Image {
        id: bgArt
        visible: false
        asynchronous: true
        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
        onStatusChanged: bgCvs.requestPaint()
        onSourceChanged: bgCvs.requestPaint()
    }

    Canvas {
        id: bgCvs
        anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.save()
            ctx.beginPath()
            ctx.roundedRect(0, 0, width, height, root.radius, root.radius)
            ctx.closePath()
            ctx.clip()
            if (bgArt.status === Image.Ready && bgArt.sourceSize.width > 0 && bgArt.sourceSize.height > 0) {
                var iw = bgArt.sourceSize.width; var ih = bgArt.sourceSize.height
                var sc = Math.max(width / iw, height / ih)
                ctx.globalAlpha = 0.62
                ctx.drawImage(bgArt, (width - iw * sc) / 2, (height - ih * sc) / 2, iw * sc, ih * sc)
                ctx.globalAlpha = 1.0
            }
            var gV = ctx.createLinearGradient(0, 0, 0, height)
            gV.addColorStop(0.0, "rgba(12, 15, 22, 0.56)")
            gV.addColorStop(0.45, "rgba(12, 15, 22, 0.42)")
            gV.addColorStop(1.0, "rgba(10, 12, 18, 0.86)")
            ctx.fillStyle = gV; ctx.fillRect(0, 0, width, height)
            ctx.restore()
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.compact ? 12 : 14
        spacing: root.compact ? 4 : 6

        RowLayout {
            Layout.fillWidth: true; spacing: 8
            Text { text: "  "; font.family: "Symbols Nerd Font"; font.pixelSize: 15; color: Qt.lighter(HibikiState.accentColor, 1.25) }
            Text {
                Layout.fillWidth: true
                text: root.player && root.player.trackTitle ? root.player.trackTitle : "Ничего не играет"
                color: "#ffffff"; font.pixelSize: root.compact ? 14 : 15; font.bold: true; elide: Text.ElideRight
            }
            Text {
                text: root.player && root.player.trackArtist ? root.player.trackArtist : "Hibiki Audio"
                color: "#d4e2f0"; font.pixelSize: 12; elide: Text.ElideRight; Layout.maximumWidth: 150
            }
        }

        Item {
            id: seekArea
            Layout.fillWidth: true; height: 28
            property real ratio: root.trackLen > 0 ? Math.min(1.0, Math.max(0.0, root.trackPos / root.trackLen)) : 0.0

            Canvas {
                id: waveCvs
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                    var cy = height / 2; var pad = 10
                    var thumbX = pad + Math.max(10, width - pad * 2) * seekArea.ratio
                    var amp = root.animAmp

                    ctx.beginPath(); ctx.moveTo(thumbX, cy); ctx.lineTo(width - pad, cy)
                    ctx.lineWidth = 2.6; ctx.lineCap = "round"; ctx.strokeStyle = "rgba(255, 255, 255, 0.32)"; ctx.stroke()

                    var c1 = HibikiState.accentColor; var c2 = HibikiState.accentAltColor; var cBright = Qt.lighter(c1, 1.38)
                    if (thumbX > pad + 2) {
                        var fg = ctx.createLinearGradient(pad, 0, thumbX, 0)
                        fg.addColorStop(0.0, root.rgbaStr(c2, 0.65)); fg.addColorStop(0.55, root.rgbaStr(c1, 0.92)); fg.addColorStop(1.0, root.rgbaStr(cBright, 1.0))
                        ctx.beginPath(); ctx.moveTo(pad, cy)
                        for (var x = pad; x <= thumbX; x += 2) {
                            var env = Math.sin(((x - pad) / Math.max(1, thumbX - pad)) * Math.PI)
                            var h = 1.6 + Math.abs(Math.sin((x - pad) * 0.095 - root.wavePhase) + Math.cos((x - pad) * 0.19 + root.wavePhase * 0.7) * 0.45) * 5.2 * env * amp
                            ctx.lineTo(x, cy - h)
                        }
                        for (var x2 = thumbX; x2 >= pad; x2 -= 2) {
                            var env2 = Math.sin(((x2 - pad) / Math.max(1, thumbX - pad)) * Math.PI)
                            var hb = 1.6 + Math.abs(Math.sin((x2 - pad) * 0.095 - root.wavePhase) + Math.cos((x2 - pad) * 0.19 + root.wavePhase * 0.7) * 0.45) * 5.2 * env2 * amp
                            ctx.lineTo(x2, cy + hb)
                        }
                        ctx.closePath(); ctx.fillStyle = fg; ctx.fill()
                        ctx.beginPath(); ctx.moveTo(pad, cy); ctx.lineTo(thumbX, cy)
                        ctx.lineWidth = 1.5; ctx.strokeStyle = "rgba(255, 255, 255, 0.72)"; ctx.stroke()
                    }

                    var glow = ctx.createRadialGradient(thumbX, cy, 2, thumbX, cy, 13)
                    glow.addColorStop(0.0, root.rgbaStr(cBright, 0.85)); glow.addColorStop(0.55, root.rgbaStr(c1, 0.35)); glow.addColorStop(1.0, root.rgbaStr(c1, 0.0))
                    ctx.beginPath(); ctx.arc(thumbX, cy, 13, 0, Math.PI * 2); ctx.fillStyle = glow; ctx.fill()

                    ctx.beginPath(); ctx.arc(thumbX, cy, 6.2, 0, Math.PI * 2)
                    ctx.fillStyle = "#121620"; ctx.fill(); ctx.lineWidth = 2.6; ctx.strokeStyle = "#ffffff"; ctx.stroke()
                }
            }

            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                function seek(mx) {
                    if (!root.player || root.trackLen <= 0) return
                    var t = Math.max(0.0, Math.min(1.0, (mx - 10) / Math.max(1, width - 20))) * root.trackLen
                    root.player.position = t; root.trackPos = t; waveCvs.requestPaint()
                }
                onPressed: (m) => seek(m.x)
                onPositionChanged: (m) => { if (pressed) seek(m.x) }
            }
        }
        Item {
            Layout.fillWidth: true; height: 36

            Text { anchors { left: parent.left; top: parent.top; topMargin: -2 } text: root.fmtTime(root.trackPos); color: "#d8e6f3"; font.pixelSize: 10; font.bold: true }
            Text { anchors { right: parent.right; top: parent.top; topMargin: -2 } text: root.fmtTime(root.trackLen); color: "#d8e6f3"; font.pixelSize: 10; font.bold: true }

            Row {
                anchors.centerIn: parent; spacing: 12

                // Shuffle
                Rectangle {
                    width: 28; height: 28; radius: 14; anchors.verticalCenter: parent.verticalCenter
                    property bool active: root.player && root.player.shuffle
                    color: active ? Qt.alpha(HibikiState.accentColor, 0.34) : (shMa.containsMouse ? "#28ffffff" : "transparent")
                    Canvas {
                        anchors.centerIn: parent; width: 13; height: 13
                        property bool act: parent.active; onActChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 13, 13)
                            ctx.strokeStyle = act ? "#ffffff" : "#c8d6e5"; ctx.lineWidth = 1.6; ctx.lineCap = "round"
                            ctx.beginPath(); ctx.moveTo(1.5, 3.5); ctx.lineTo(4.5, 3.5); ctx.lineTo(8.5, 9.5); ctx.lineTo(11.5, 9.5); ctx.stroke()
                            ctx.beginPath(); ctx.moveTo(1.5, 9.5); ctx.lineTo(4.5, 9.5); ctx.lineTo(8.5, 3.5); ctx.lineTo(11.5, 3.5); ctx.stroke()
                        }
                    }
                    MouseArea { id: shMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canControl) root.player.shuffle = !root.player.shuffle }
                }

                // Prev
                Rectangle {
                    width: 32; height: 32; radius: 16; anchors.verticalCenter: parent.verticalCenter
                    color: prevMa.containsMouse ? "#2cffffff" : "transparent"
                    Canvas {
                        anchors.centerIn: parent; width: 13; height: 13
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 13, 13); ctx.fillStyle = "#ffffff"
                            ctx.fillRect(1.5, 1.5, 2, 10)
                            ctx.beginPath(); ctx.moveTo(11.5, 1.5); ctx.lineTo(4.5, 6.5); ctx.lineTo(11.5, 11.5); ctx.closePath(); ctx.fill()
                        }
                    }
                    MouseArea { id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoPrevious) root.player.previous() }
                }

                // Play / Pause
                Rectangle {
                    width: 38; height: 38; radius: 19; anchors.verticalCenter: parent.verticalCenter
                    color: playMa.containsMouse ? Qt.alpha(HibikiState.accentColor, 0.58) : Qt.alpha(HibikiState.accentColor, 0.38)
                    border.width: 1.2; border.color: Qt.lighter(HibikiState.accentColor, 1.35)
                    Canvas {
                        anchors.centerIn: parent; width: 14; height: 14
                        property bool pl: root.isPlaying; onPlChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 14, 14); ctx.fillStyle = "#ffffff"
                            if (pl) { ctx.fillRect(2.5, 1.5, 3, 11); ctx.fillRect(8.5, 1.5, 3, 11) }
                            else { ctx.beginPath(); ctx.moveTo(3, 1.5); ctx.lineTo(12.5, 7); ctx.lineTo(3, 12.5); ctx.closePath(); ctx.fill() }
                        }
                    }
                    MouseArea { id: playMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying() }
                }

                // Next
                Rectangle {
                    width: 32; height: 32; radius: 16; anchors.verticalCenter: parent.verticalCenter
                    color: nextMa.containsMouse ? "#2cffffff" : "transparent"
                    Canvas {
                        anchors.centerIn: parent; width: 13; height: 13
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 13, 13); ctx.fillStyle = "#ffffff"
                            ctx.fillRect(9.5, 1.5, 2, 10)
                            ctx.beginPath(); ctx.moveTo(1.5, 1.5); ctx.lineTo(8.5, 6.5); ctx.lineTo(1.5, 11.5); ctx.closePath(); ctx.fill()
                        }
                    }
                    MouseArea { id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoNext) root.player.next() }
                }

                // Repeat
                Rectangle {
                    width: 28; height: 28; radius: 14; anchors.verticalCenter: parent.verticalCenter
                    property int st: root.player ? root.player.loopStatus : MprisLoopState.None
                    property bool active: st !== MprisLoopState.None
                    color: active ? Qt.alpha(HibikiState.accentColor, 0.34) : (lpMa.containsMouse ? "#28ffffff" : "transparent")
                    Canvas {
                        anchors.centerIn: parent; width: 13; height: 13
                        property bool act: parent.active; onActChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 13, 13)
                            ctx.strokeStyle = act ? "#ffffff" : "#c8d6e5"; ctx.lineWidth = 1.6; ctx.lineCap = "round"
                            ctx.strokeRect(2, 3, 9, 7)
                        }
                    }
                    MouseArea {
                        id: lpMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!root.player || !root.player.canControl) return
                            if (root.player.loopStatus === MprisLoopState.None) root.player.loopStatus = MprisLoopState.Playlist
                            else if (root.player.loopStatus === MprisLoopState.Playlist) root.player.loopStatus = MprisLoopState.Track
                            else root.player.loopStatus = MprisLoopState.None
                        }
                    }
                }
            }
        }
    }
}
