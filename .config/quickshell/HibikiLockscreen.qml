import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import Quickshell.Io

Scope {
    id: root
    property bool locked: false
    property string passInput: ""
    property string statusMsg: ""
    property bool checking: false
    property bool shakeTrigger: false
    property string detectedWall: "/dev/null"
    property string avatarPath: ""

    property string weatherTemp: "--°"
    property string weatherDesc: "Обнинск"
    property var player: Mpris.players.values.length > 0 ? Mpris.players.values.slice().pop() : null
    property bool isPlaying: player && player.isPlaying

    readonly property string activeWall: String(HibikiState.lockWallpaper || "") !== "" ? String(HibikiState.lockWallpaper) : (String(HibikiState.currentWallpaper || "") !== "" ? String(HibikiState.currentWallpaper) : String(detectedWall || ""))

    Component.onCompleted: { wallQuery.running = true; avQuery.running = true }
    function lockNow() {
        passInput = ""
        statusMsg = ""
        checking = false
        wallQuery.running = false; wallQuery.running = true
        avQuery.running = false; avQuery.running = true
        wFetch.running = false; wFetch.running = true
        locked = true
    }

    function submitPassword() {
        if (checking || passInput.length === 0) return
        checking = true
        statusMsg = "Проверка..."
        pam.start()
    }

    IpcHandler {
        target: "lockscreen"
        function lock(): void { root.lockNow() }
        function unlock(): void { root.locked = false }
    }

    Process {
        id: avQuery
        command: ["sh", "-c", "for f in $HOME/.face $HOME/.face.icon /var/lib/AccountsService/icons/$USER; do [ -f $f ] && echo $f && break; done"]
        stdout: SplitParser { onRead: function(l) { if (l.trim() !== "") root.avatarPath = l.trim() } }
    }
    Process {
        id: wallQuery
        command: ["python3", "-c", "import subprocess, pathlib, re; out = subprocess.run(['awww', 'query'], capture_output=True, text=True).stdout; m = re.search(r'image:\s*(.+)', out); p = m.group(1).strip() if m else ''; cands = [p] + [x.read_text(errors='ignore').strip().splitlines()[-1] for d in ['.cache/awww', '.cache/swww'] for x in (pathlib.Path.home()/d).glob('*') if x.is_file()]; print(next((c for c in cands if c and pathlib.Path(c).is_file()), ''))"]
        stdout: SplitParser {
            onRead: function(line) {
                var s = line.trim()
                if (s !== "") root.detectedWall = s
            }
        }
    }

    PamContext {
        id: pam
        configDirectory: "/etc/pam.d"
        config: "login"
        onPamMessage: { if (responseRequired) respond(root.passInput) }
        onCompleted: (result) => {
            root.checking = false
            if (result === PamResult.Success) {
                root.passInput = ""; root.statusMsg = ""; root.locked = false
            } else {
                root.passInput = ""; root.statusMsg = "Неверный пароль"; root.shakeTrigger = !root.shakeTrigger
            }
        }
    }

    Process {
        id: wFetch
        command: ["curl", "-fsS", "https://open-meteo.com"]
        stdout: SplitParser {
            onRead: function(line) {
                try {
                    var c = JSON.parse(line).current
                    root.weatherTemp = Math.round(c.temperature_2m) + "°C"
                    root.weatherDesc = "Ощущается " + Math.round(c.apparent_temperature) + "°"
                } catch (e) {}
            }
        }
    }

    Process { id: sysAct }

    WlSessionLock {
        id: sessionLock
        locked: root.locked

        WlSessionLockSurface {
            id: surf
            color: "#090c12"

            property bool isPrimary: !surf.screen || surf.screen.name === HibikiState.activeOutput
            property color accentCol: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor) ? "#e8f1fa" : HibikiState.accentColor
            property color pillBg: HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : "#77111622"
            property color pillBrd: HibikiState.uiTheme === "m3" ? Qt.alpha(accentCol, 0.30) : "#44ffffff"
            property int pillRad: HibikiState.uiTheme === "m3" ? 14 : 22

            property string hhmm: Qt.formatTime(new Date(), "HH:mm")
            property string fullDate: Qt.formatDate(new Date(), "dddd, d MMMM")

            Timer {
                interval: 1000; running: root.locked; repeat: true
                onTriggered: { var d = new Date(); surf.hhmm = Qt.formatTime(d, "HH:mm"); surf.fullDate = Qt.formatDate(d, "dddd, d MMMM") }
            }

            // Обои + шейдерный блюр (размытый фон как на референсах)
            Image {
                id: rawWall
                anchors.fill: parent
                source: root.activeWall !== "" ? ("file://" + root.activeWall) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: blurShader.status !== ShaderEffect.Ready
            }
            ShaderEffect {
                id: blurShader
                anchors.fill: parent
                visible: rawWall.status === Image.Ready
                property real cornerRadius: 0.0
                property color baseColor: "#550c1018"
                property vector2d resolution: Qt.vector2d(width, height)
                property vector4d winRect: Qt.vector4d(0, 0, width, height)
                property vector2d screenSize: Qt.vector2d(width, height)
                property real hasBg: rawWall.status === Image.Ready ? 1.0 : 0.0
                property variant bgTex: rawWall
                fragmentShader: Qt.resolvedUrl("m3_blur.frag.qsb")
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#77080b10" }
                    GradientStop { position: 0.5; color: "#44080b10" }
                    GradientStop { position: 1.0; color: "#9906080c" }
                }
            }

            Item {
                id: keyCatcher
                anchors.fill: parent
                focus: true
                Component.onCompleted: forceActiveFocus()
                Keys.onPressed: (ev) => {
                    if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { root.submitPassword(); ev.accepted = true }
                    else if (ev.key === Qt.Key_Backspace) { if (root.passInput.length > 0) root.passInput = root.passInput.slice(0, -1); ev.accepted = true }
                    else if (ev.key === Qt.Key_Escape) { root.passInput = ""; root.statusMsg = ""; ev.accepted = true }
                    else if (ev.text && ev.text.length > 0 && !(ev.modifiers & Qt.ControlModifier) && !(ev.modifiers & Qt.AltModifier)) {
                        root.passInput += ev.text
                        if (root.statusMsg === "Неверный пароль") root.statusMsg = ""
                        ev.accepted = true
                    }
                }
                MouseArea { anchors.fill: parent; onPressed: keyCatcher.forceActiveFocus() }
            }
            RowLayout {
                visible: surf.isPrimary
                anchors { top: parent.top; left: parent.left; right: parent.right; margins: 28 }
                spacing: 10
                Rectangle {
                    height: 44; width: wRow.implicitWidth + 28; radius: surf.pillRad
                    color: surf.pillBg; border.width: 1; border.color: surf.pillBrd
                    RowLayout {
                        id: wRow; anchors.centerIn: parent; spacing: 10
                        Canvas {
                            width: 18; height: 18
                            onPaint: {
                                var ctx = getContext("2d"); ctx.clearRect(0, 0, 18, 18)
                                ctx.fillStyle = surf.accentCol; ctx.beginPath(); ctx.arc(9, 9, 4.5, 0, Math.PI * 2); ctx.fill()
                                ctx.strokeStyle = surf.accentCol; ctx.lineWidth = 1.6; ctx.lineCap = "round"
                                for (var i = 0; i < 8; i++) { var a = i * Math.PI / 4; ctx.beginPath(); ctx.moveTo(9 + Math.cos(a)*6.5, 9 + Math.sin(a)*6.5); ctx.lineTo(9 + Math.cos(a)*8.2, 9 + Math.sin(a)*8.2); ctx.stroke() }
                            }
                        }
                        Text { text: root.weatherTemp; color: "#ffffff"; font.pixelSize: 16; font.bold: true }
                        Text { text: root.weatherDesc; color: "#b8c8d8"; font.pixelSize: 12 }
                    }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    height: 36; width: langT.implicitWidth + 22; radius: 18; color: surf.pillBg; border.width: 1; border.color: surf.pillBrd
                    Text { id: langT; anchors.centerIn: parent; text: HibikiState.kbdLayout || "EN"; color: surf.accentCol; font.pixelSize: 12; font.bold: true }
                }
                Rectangle {
                    height: 36; width: btT.implicitWidth + 24; radius: 18; color: surf.pillBg; border.width: 1; border.color: surf.pillBrd
                    Text { id: btT; anchors.centerIn: parent; text: HibikiState.btPowered ? "BT On" : "BT Off"; color: "#d8e6f3"; font.pixelSize: 11; font.bold: true }
                }
                Rectangle {
                    height: 36; width: netT.implicitWidth + 24; radius: 18; color: surf.pillBg; border.width: 1; border.color: surf.pillBrd
                    Text { id: netT; anchors.centerIn: parent; text: HibikiState.wifiSsid || "Online"; color: "#d8e6f3"; font.pixelSize: 11; font.bold: true }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent; spacing: 14
                Text { Layout.alignment: Qt.AlignHCenter; text: surf.hhmm; color: surf.accentCol; font.pixelSize: surf.isPrimary ? 116 : 92; font.bold: true; font.letterSpacing: -3 }
                Text { Layout.alignment: Qt.AlignHCenter; Layout.topMargin: -14; text: surf.fullDate; color: "#eef5fc"; font.pixelSize: 18; font.bold: true }
                Item { visible: surf.isPrimary; height: 10; width: 1 }
                Rectangle {
                    visible: surf.isPrimary; Layout.alignment: Qt.AlignHCenter
                    width: 78; height: 78; radius: 39; color: "#22ffffff"; border.width: 2; border.color: surf.accentCol
                    Image {
                        id: avImg; visible: false
                        source: root.avatarPath !== "" ? ("file://" + root.avatarPath) : ""
                        onStatusChanged: avCvs.requestPaint()
                        onSourceChanged: avCvs.requestPaint()
                    }
                    Canvas {
                        id: avCvs; anchors.fill: parent; anchors.margins: 2
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                            ctx.save(); ctx.beginPath(); ctx.arc(width / 2, height / 2, width / 2, 0, Math.PI * 2); ctx.closePath(); ctx.clip()
                            if (avImg.status === Image.Ready && avImg.sourceSize.width > 0) {
                                var iw = avImg.sourceSize.width; var ih = avImg.sourceSize.height
                                var sc = Math.max(width / iw, height / ih)
                                ctx.fillStyle = "#161b26"; ctx.fillRect(0, 0, width, height)
                                ctx.drawImage(avImg, (width - iw * sc) / 2, (height - ih * sc) / 2, iw * sc, ih * sc)
                            } else {
                                ctx.fillStyle = surf.accentCol
                                ctx.beginPath(); ctx.arc(width / 2, height * 0.38, width * 0.17, 0, Math.PI * 2); ctx.fill()
                                ctx.beginPath(); ctx.arc(width / 2, height * 0.86, width * 0.31, Math.PI, 0); ctx.fill()
                            }
                            ctx.restore()
                        }
                    }
                }
                Text { visible: surf.isPrimary; Layout.alignment: Qt.AlignHCenter; text: "Добро пожаловать, " + (Quickshell.env("USER") || "hibiki"); color: "#b8c8d8"; font.pixelSize: 12 }
                Rectangle {
                    id: passBox; visible: surf.isPrimary; Layout.alignment: Qt.AlignHCenter
                    width: 290; height: 46; radius: 23; color: surf.pillBg; border.width: 1.5
                    border.color: root.statusMsg === "Неверный пароль" ? "#ff6b6b" : (root.passInput.length > 0 ? surf.accentCol : surf.pillBrd)
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 10; spacing: 10
                        Canvas {
                            width: 14; height: 14
                            onPaint: { var ctx = getContext("2d"); ctx.clearRect(0, 0, 14, 14); ctx.strokeStyle = surf.accentCol; ctx.lineWidth = 1.6; ctx.strokeRect(3, 6.5, 8, 6); ctx.beginPath(); ctx.arc(7, 6.5, 2.8, Math.PI, 0); ctx.stroke() }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.passInput.length > 0 ? "•".repeat(root.passInput.length) : (root.statusMsg !== "" ? root.statusMsg : "Enter your password")
                            color: root.statusMsg === "Неверный пароль" ? "#ff8787" : (root.passInput.length > 0 ? "#ffffff" : "#8fa3b8")
                            font.pixelSize: root.passInput.length > 0 ? 16 : 13; elide: Text.ElideRight
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 15; color: root.passInput.length > 0 ? surf.accentCol : "#1cffffff"
                            Text { anchors.centerIn: parent; text: "→"; color: root.passInput.length > 0 ? "#10151e" : "#b8c8d8"; font.pixelSize: 14; font.bold: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.submitPassword() }
                        }
                    }
                }
            }
            RowLayout {
                visible: surf.isPrimary
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 28 }
                spacing: 16
                Rectangle {
                    visible: root.player !== null; height: 54; width: 290; radius: surf.pillRad; color: surf.pillBg; border.width: 1; border.color: surf.pillBrd; clip: true
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 8; spacing: 10
                        Rectangle {
                            width: 38; height: 38; radius: 10; color: "#22ffffff"
                            Image {
                                id: mArtImg; visible: false
                                source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
                                onStatusChanged: mArtCvs.requestPaint()
                                onSourceChanged: mArtCvs.requestPaint()
                            }
                            Canvas {
                                id: mArtCvs; anchors.fill: parent
                                onPaint: {
                                    var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
                                    ctx.save(); ctx.beginPath(); ctx.roundedRect(0, 0, width, height, 10, 10); ctx.closePath(); ctx.clip()
                                    if (mArtImg.status === Image.Ready && mArtImg.sourceSize.width > 0) {
                                        var iw = mArtImg.sourceSize.width; var ih = mArtImg.sourceSize.height
                                        var sc = Math.max(width / iw, height / ih)
                                        ctx.drawImage(mArtImg, (width - iw * sc) / 2, (height - ih * sc) / 2, iw * sc, ih * sc)
                                    } else {
                                        ctx.fillStyle = Qt.alpha(surf.accentCol, 0.25); ctx.fillRect(0, 0, width, height)
                                    }
                                    ctx.restore()
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { text: root.player && root.player.trackTitle ? root.player.trackTitle : "Paused"; color: "#ffffff"; font.pixelSize: 12; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true }
                            Text { text: root.player && root.player.trackArtist ? root.player.trackArtist : ""; color: "#98a8b8"; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }
                        }
                        Rectangle {
                            width: 32; height: 32; radius: 16; color: Qt.alpha(surf.accentCol, 0.25)
                            Canvas {
                                anchors.centerIn: parent; width: 12; height: 12; property bool pl: root.isPlaying; onPlChanged: requestPaint()
                                onPaint: { var ctx = getContext("2d"); ctx.clearRect(0, 0, 12, 12); ctx.fillStyle = "#ffffff"; if (pl) { ctx.fillRect(2, 1.5, 2.8, 9); ctx.fillRect(7.2, 1.5, 2.8, 9) } else { ctx.beginPath(); ctx.moveTo(2.5, 1.5); ctx.lineTo(10.5, 6); ctx.lineTo(2.5, 10.5); ctx.closePath(); ctx.fill() } }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying() }
                        }
                    }
                }
                Item { Layout.fillWidth: true }
                Rectangle {
                    height: 46; width: pwrRow.implicitWidth + 24; radius: 23; color: surf.pillBg; border.width: 1; border.color: surf.pillBrd
                    Row {
                        id: pwrRow; anchors.centerIn: parent; spacing: 10
                        Repeater {
                            model: [
                                { kind: "exit", cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"] },
                                { kind: "off", cmd: ["systemctl", "poweroff"] },
                                { kind: "sleep", cmd: ["systemctl", "suspend"] },
                                { kind: "reb", cmd: ["systemctl", "reboot"] }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: 32; height: 32; radius: 16; color: pMa.containsMouse ? Qt.alpha(surf.accentCol, 0.28) : "transparent"
                                Canvas {
                                    anchors.centerIn: parent; width: 15; height: 15; property bool hov: pMa.containsMouse; onHovChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.clearRect(0, 0, 15, 15); ctx.strokeStyle = hov ? surf.accentCol : "#d8e6f3"; ctx.lineWidth = 1.7; ctx.lineCap = "round"
                                        if (modelData.kind === "exit") { ctx.beginPath(); ctx.moveTo(7, 2.5); ctx.lineTo(3, 2.5); ctx.lineTo(3, 12.5); ctx.lineTo(7, 12.5); ctx.stroke(); ctx.beginPath(); ctx.moveTo(6.5, 7.5); ctx.lineTo(12.5, 7.5); ctx.moveTo(10, 5); ctx.lineTo(12.5, 7.5); ctx.lineTo(10, 10); ctx.stroke() }
                                        else if (modelData.kind === "off") { ctx.beginPath(); ctx.arc(7.5, 8, 4.8, -Math.PI * 0.28, Math.PI * 1.28); ctx.stroke(); ctx.beginPath(); ctx.moveTo(7.5, 2.2); ctx.lineTo(7.5, 7.2); ctx.stroke() }
                                        else if (modelData.kind === "sleep") { ctx.beginPath(); ctx.arc(8.2, 7.5, 5, Math.PI * 0.65, Math.PI * 1.85); ctx.stroke() }
                                        else if (modelData.kind === "reb") { ctx.beginPath(); ctx.arc(7.5, 7.5, 4.8, 0.3, Math.PI * 1.75); ctx.stroke(); ctx.beginPath(); ctx.moveTo(10.5, 2.5); ctx.lineTo(12.2, 4.8); ctx.lineTo(9.5, 5.2); ctx.stroke() }
                                    }
                                }
                                MouseArea { id: pMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { sysAct.command = modelData.cmd; sysAct.running = false; sysAct.running = true } }
                            }
                        }
                    }
                }
            }
        }
    }
}
