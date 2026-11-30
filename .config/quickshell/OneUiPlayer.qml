import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris

Rectangle {
    id: root
    property bool compact: false
    property bool showLyricsBtn: false
    property var player: {
        var arr = Mpris.players.values
        for (var i = arr.length - 1; i >= 0; i--) if (arr[i] && arr[i].isPlaying) return arr[i]
        return arr.length > 0 ? arr[arr.length - 1] : null
    }
    property bool isPlaying: player && player.isPlaying
    property real trackPos: player ? player.position : 0
    property real trackLen: player ? player.length : 0
    property real wavePhase: 0.0
    property real animAmp: isPlaying ? 1.0 : 0.0
    property color coverAccent: HibikiState.accentColor
    property color coverAccentAlt: HibikiState.accentAltColor
    Behavior on coverAccent { ColorAnimation { duration: 450 } }
    Behavior on coverAccentAlt { ColorAnimation { duration: 450 } }
    Behavior on animAmp { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }

    function fmtTime(sec) {
        if (!sec || sec < 0) return "0:00"
        var m = Math.floor(sec / 60); var s = Math.floor(sec % 60)
        return m + ":" + (s < 10 ? "0" : "") + s
    }
    function rgbaStr(col, a) {
        return "rgba(" + Math.round(col.r * 255) + "," + Math.round(col.g * 255) + "," + Math.round(col.b * 255) + "," + a + ")"
    }

    Timer {
        interval: 33; running: root.visible && root.isPlaying; repeat: true
        onTriggered: { root.wavePhase += 0.11; if (root.player) root.trackPos = root.player.position; waveCvs.requestPaint() }
    }
    onAnimAmpChanged: waveCvs.requestPaint()
    onTrackPosChanged: waveCvs.requestPaint()

    Layout.fillWidth: true
    implicitHeight: compact ? 162 : 172
    radius: HibikiState.uiTheme === "m3" ? 20 : 28
    color: "transparent"
    border.width: 1
    border.color: HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.25) : "#38ffffff"
    clip: true

    Image {
        id: coverImg; visible: false
        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
        onStatusChanged: bgCvs.requestPaint()
        onSourceChanged: bgCvs.requestPaint()
    }
    Canvas {
        id: bgCvs; anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
            var r = HibikiState.uiTheme === "m3" ? 18 : 24
            ctx.save(); ctx.beginPath(); ctx.roundedRect(0, 0, width, height, r, r); ctx.closePath(); ctx.clip()
            if (coverImg.status === Image.Ready && coverImg.sourceSize.width > 0) {
                var iw = coverImg.sourceSize.width; var ih = coverImg.sourceSize.height
                var sc = Math.max(width / iw, height / ih)
                ctx.drawImage(coverImg, (width - iw * sc) / 2, (height - ih * sc) / 2, iw * sc, ih * sc)
                var g = ctx.createLinearGradient(0, 0, 0, height)
                g.addColorStop(0.0, "rgba(10, 13, 20, 0.62)")
                g.addColorStop(0.5, "rgba(10, 13, 20, 0.48)")
                g.addColorStop(1.0, "rgba(8, 10, 16, 0.86)")
                // Извлекаем самый насыщенный цвет обложки для шёлковой волны One UI 9
                try {
                    var imgData = ctx.getImageData(Math.floor(width * 0.15), Math.floor(height * 0.15), Math.floor(width * 0.7), Math.floor(height * 0.7)).data
                    var bestR = 166; var bestG = 227; var bestB = 233; var bestScore = -1
                    for (var k = 0; k < imgData.length; k += 64) {
                        var r0 = imgData[k]; var g0 = imgData[k+1]; var b0 = imgData[k+2]
                        var mx = Math.max(r0, g0, b0); var mn = Math.min(r0, g0, b0)
                        var sat = mx > 0 ? (mx - mn) / mx : 0
                        var lum = (r0 + g0 + b0) / 3.0
                        if (lum > 35 && lum < 235) {
                            var sc2 = sat * 2.2 + (lum / 255.0) * 0.5
                            if (sc2 > bestScore) { bestScore = sc2; bestR = r0; bestG = g0; bestB = b0 }
                        }
                    }
                    if (bestScore > 0.22) {
                        var cDom = Qt.rgba(bestR / 255.0, bestG / 255.0, bestB / 255.0, 1.0)
                        root.coverAccent = Qt.lighter(cDom, 1.28)
                        root.coverAccentAlt = Qt.darker(cDom, 1.15)
                    } else {
                        root.coverAccent = HibikiState.accentColor
                        root.coverAccentAlt = HibikiState.accentAltColor
                    }
                } catch (e) {}

                ctx.fillStyle = g; ctx.fillRect(0, 0, width, height)
            } else {
                root.coverAccent = HibikiState.accentColor
                root.coverAccentAlt = HibikiState.accentAltColor
                ctx.fillStyle = "rgba(255, 255, 255, 0.07)"; ctx.fillRect(0, 0, width, height)
            }
            ctx.restore()
        }
    }

    ColumnLayout {
        anchors { fill: parent; leftMargin: 15; rightMargin: 15; topMargin: 11; bottomMargin: 7 }
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            Text { text: root.player && root.player.identity ? root.player.identity : "This PC"; color: "#d4e0ec"; font.pixelSize: 12; font.bold: true }
            Item { Layout.fillWidth: true }
            Canvas {
                width: 18; height: 18
                onPaint: {
                    var ctx = getContext("2d"); ctx.clearRect(0, 0, 18, 18); ctx.strokeStyle = "#e8f2fc"; ctx.lineWidth = 1.7; ctx.lineCap = "round"; ctx.lineJoin = "round"
                    ctx.beginPath(); ctx.moveTo(3, 6); ctx.lineTo(7, 6); ctx.lineTo(11, 3); ctx.lineTo(11, 15); ctx.lineTo(7, 12); ctx.lineTo(3, 12); ctx.closePath(); ctx.stroke()
                    ctx.beginPath(); ctx.arc(12.5, 9, 3.2, -0.7, 0.7); ctx.stroke()
                }
            }
        }
        Text {
            Layout.fillWidth: true
            text: root.player && root.player.trackTitle ? (root.player.trackTitle + (root.player.trackArtist ? (" - " + root.player.trackArtist) : "")) : "Ничего не играет"
            color: "#ffffff"; font.pixelSize: 15; font.bold: true; elide: Text.ElideRight
        }
        Item {
            id: seekArea; Layout.fillWidth: true; Layout.preferredHeight: 26
            property real ratio: root.trackLen > 0 ? Math.min(1.0, Math.max(0.0, root.trackPos / root.trackLen)) : 0.0

            Canvas {
                id: waveCvs; anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                    var cy = height / 2; var pad = 10; var span = Math.max(10, width - pad * 2)
                    var thumbX = pad + span * seekArea.ratio; var amp = root.animAmp

                    ctx.beginPath(); ctx.moveTo(thumbX, cy); ctx.lineTo(width - pad, cy)
                    ctx.lineWidth = 2.6; ctx.lineCap = "round"; ctx.strokeStyle = "rgba(255, 255, 255, 0.28)"; ctx.stroke()

                    var c1 = root.coverAccent; var c2 = root.coverAccentAlt; var c3 = Qt.lighter(c1, 1.32)
                    if (thumbX > pad + 4) {
                        var progW = thumbX - pad
                        var layers = [
                            { freq: 0.042, spd: 1.0, ph: 0.0, h: 9.5, colA: root.rgbaStr(c2, 0.55), colB: root.rgbaStr(c1, 0.65) },
                            { freq: 0.058, spd: -0.8, ph: 1.9, h: 8.2, colA: root.rgbaStr(c1, 0.62), colB: root.rgbaStr(c3, 0.72) },
                            { freq: 0.033, spd: 1.35, ph: 3.6, h: 6.8, colA: root.rgbaStr(c3, 0.48), colB: root.rgbaStr(c2, 0.68) }
                        ]
                        for (var l = 0; l < layers.length; l++) {
                            var L = layers[l]
                            var grd = ctx.createLinearGradient(pad, 0, thumbX, 0)
                            grd.addColorStop(0.0, "rgba(255,255,255,0.0)"); grd.addColorStop(0.35, L.colA); grd.addColorStop(0.85, L.colB); grd.addColorStop(1.0, "rgba(255,255,255,0.15)")
                            ctx.beginPath(); ctx.moveTo(pad, cy)
                            for (var x = pad; x <= thumbX; x += 2) {
                                var norm = (x - pad) / progW; var env = Math.pow(Math.sin(norm * Math.PI), 1.35)
                                var w = Math.max(0.0, Math.sin((x - pad) * L.freq - root.wavePhase * L.spd + L.ph))
                                ctx.lineTo(x, cy - w * L.h * env * amp)
                            }
                            for (var x2 = thumbX; x2 >= pad; x2 -= 2) {
                                var norm2 = (x2 - pad) / progW; var env2 = Math.pow(Math.sin(norm2 * Math.PI), 1.35)
                                var w2 = Math.max(0.0, Math.cos((x2 - pad) * (L.freq * 0.85) + root.wavePhase * L.spd - L.ph))
                                ctx.lineTo(x2, cy + w2 * (L.h * 0.78) * env2 * amp)
                            }
                            ctx.closePath(); ctx.fillStyle = grd; ctx.fill()
                        }
                        ctx.beginPath(); ctx.moveTo(pad, cy); ctx.lineTo(thumbX, cy)
                        ctx.lineWidth = 2.4; ctx.lineCap = "round"; ctx.strokeStyle = "rgba(255, 255, 255, 0.90)"; ctx.stroke()
                    }

                    var glow = ctx.createRadialGradient(thumbX, cy, 2, thumbX, cy, 14)
                    glow.addColorStop(0.0, root.rgbaStr(c1, 0.85)); glow.addColorStop(1.0, "rgba(0,0,0,0)")
                    ctx.beginPath(); ctx.arc(thumbX, cy, 14, 0, Math.PI * 2); ctx.fillStyle = glow; ctx.fill()
                    ctx.beginPath(); ctx.arc(thumbX, cy, 5.8, 0, Math.PI * 2); ctx.fillStyle = c1; ctx.fill()
                    ctx.lineWidth = 2.2; ctx.strokeStyle = "#ffffff"; ctx.stroke()
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                function seekAt(mx) {
                    if (!root.player || !root.player.canSeek || root.trackLen <= 0) return
                    var r = Math.max(0.0, Math.min(1.0, (mx - 10) / Math.max(10, width - 20)))
                    root.player.position = r * root.trackLen; root.trackPos = root.player.position
                }
                onPressed: (m) => seekAt(m.x)
                onPositionChanged: (m) => { if (pressed) seekAt(m.x) }
            }
        }
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: -8
            Text { text: root.fmtTime(root.trackPos); color: "#b8c6d4"; font.pixelSize: 11 }
            Item { Layout.fillWidth: true }
            Text { text: root.fmtTime(root.trackLen); color: "#b8c6d4"; font.pixelSize: 11 }
        }
        Item {
            Layout.fillWidth: true; Layout.preferredHeight: 30; Layout.topMargin: -4
            Row {
                anchors.centerIn: parent; spacing: 22
                Rectangle {
                    width: 30; height: 30; radius: 15; anchors.verticalCenter: parent.verticalCenter
                    property bool active: root.player && root.player.shuffle
                    color: active ? Qt.alpha(HibikiState.accentColor, 0.30) : (shMa.containsMouse ? "#22ffffff" : "transparent")
                    Canvas {
                        anchors.centerIn: parent; width: 15; height: 15; property bool act: parent.active; onActChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 15, 15); ctx.strokeStyle = act ? HibikiState.accentColor : "#e6eff8"; ctx.lineWidth = 1.7; ctx.lineCap = "round"
                            ctx.beginPath(); ctx.moveTo(2, 4); ctx.lineTo(5.5, 4); ctx.lineTo(9.5, 11); ctx.lineTo(13, 11); ctx.stroke()
                            ctx.beginPath(); ctx.moveTo(2, 11); ctx.lineTo(5.5, 11); ctx.lineTo(9.5, 4); ctx.lineTo(13, 4); ctx.stroke()
                        }
                    }
                    MouseArea { id: shMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canControl) root.player.shuffle = !root.player.shuffle }
                }
                Rectangle {
                    width: 32; height: 32; radius: 16; anchors.verticalCenter: parent.verticalCenter; color: prevMa.containsMouse ? "#22ffffff" : "transparent"
                    Canvas {
                        anchors.centerIn: parent; width: 14; height: 14
                        onPaint: { var ctx = getContext("2d"); ctx.clearRect(0, 0, 14, 14); ctx.fillStyle = "#ffffff"; ctx.fillRect(2, 2, 2, 10); ctx.beginPath(); ctx.moveTo(12, 2); ctx.lineTo(5, 7); ctx.lineTo(12, 12); ctx.closePath(); ctx.fill() }
                    }
                    MouseArea { id: prevMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoPrevious) root.player.previous() }
                }
                Rectangle {
                    width: 36; height: 36; radius: 18; anchors.verticalCenter: parent.verticalCenter; color: playMa.containsMouse ? "#2cffffff" : "transparent"
                    Canvas {
                        anchors.centerIn: parent; width: 16; height: 16; property bool pl: root.isPlaying; onPlChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 16, 16); ctx.fillStyle = "#ffffff"
                            if (pl) { ctx.fillRect(3, 2, 3.2, 12); ctx.fillRect(9.8, 2, 3.2, 12) }
                            else { ctx.beginPath(); ctx.moveTo(3.5, 2); ctx.lineTo(13.5, 8); ctx.lineTo(3.5, 14); ctx.closePath(); ctx.fill() }
                        }
                    }
                    MouseArea { id: playMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying() }
                }
                Rectangle {
                    width: 32; height: 32; radius: 16; anchors.verticalCenter: parent.verticalCenter; color: nextMa.containsMouse ? "#22ffffff" : "transparent"
                    Canvas {
                        anchors.centerIn: parent; width: 14; height: 14
                        onPaint: { var ctx = getContext("2d"); ctx.clearRect(0, 0, 14, 14); ctx.fillStyle = "#ffffff"; ctx.fillRect(10, 2, 2, 10); ctx.beginPath(); ctx.moveTo(2, 2); ctx.lineTo(9, 7); ctx.lineTo(2, 12); ctx.closePath(); ctx.fill() }
                    }
                    MouseArea { id: nextMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canGoNext) root.player.next() }
                }
                Rectangle {
                    width: 30; height: 30; radius: 15; anchors.verticalCenter: parent.verticalCenter
                    property int st: (root.player && root.player.loopStatus !== undefined) ? root.player.loopStatus : MprisLoopState.None
                    property bool active: st !== MprisLoopState.None
                    color: active ? Qt.alpha(HibikiState.accentColor, 0.30) : (lpMa.containsMouse ? "#22ffffff" : "transparent")
                    Canvas {
                        anchors.centerIn: parent; width: 16; height: 16; property bool act: parent.active; onActChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 16, 16); ctx.strokeStyle = act ? HibikiState.accentColor : "#e6eff8"; ctx.lineWidth = 1.6
                            ctx.beginPath(); ctx.arc(8, 8, 6, 0, Math.PI * 2); ctx.stroke()
                            ctx.beginPath(); ctx.moveTo(8, 5); ctx.lineTo(8, 11); ctx.moveTo(5, 8); ctx.lineTo(11, 8); ctx.stroke()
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
