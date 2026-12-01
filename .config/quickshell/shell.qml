import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Hibiki UI — three independent glass islands, one bar per output.
ShellRoot {
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: 42
            color: "transparent"
            exclusiveZone: 42

            property string home: Quickshell.env("HOME")
            property var state: ({
                workspaces: [], focusedWindow: "",
                time: "--:--", date: "---, -- ---",
                layout: "EN", volume: 0, muted: false, micMuted: false,
                cpu: 0, gpu: 0, ram: 0, cpuTemp: null, gpuTemp: null,
                notifications: 0
            })
            property string outputName: screen ? screen.name : ""

            // Keyboard layout state, filled from niri events.
            property var kbNames: []
            property int kbIdx: -1

            function kbLabel(name) {
                var n = (name || "").toLowerCase()
                if (n.indexOf("russian") >= 0 || n.indexOf("рус") >= 0) return "RU"
                if (n.indexOf("english") >= 0) return "EN"
                return (name || "--").substring(0, 2).toUpperCase()
            }

            function layoutLabel() {
                if (kbNames.length > 0 && kbIdx >= 0 && kbIdx < kbNames.length)
                    return kbLabel(kbNames[kbIdx])
                return state.layout || "EN"
            }

            function refreshState(raw) {
                try {
                    state = JSON.parse(raw)
                } catch (e) {
                    // Keep the last good snapshot if a command temporarily fails.
                }
            }

            function run(command) {
                actionProc.command = command
                actionProc.running = false
                actionProc.running = true
            }

            Process {
                id: pollProc
                command: ["/usr/bin/env", "python3", bar.home + "/.config/quickshell/poll.sh"]
                stdout: StdioCollector {
                    id: pollCollector
                    onStreamFinished: bar.refreshState(text)
                }
            }
            Process { id: actionProc; command: []; running: false }

            Timer {
                interval: 1200
                running: true
                repeat: true
                triggeredOnStart: true
                onTriggered: {
                    pollProc.running = false
                    pollProc.running = true
                }
            }

            Item {
                anchors.fill: parent

                // LEFT — monitor-local Niri workspaces and active window title.
                GlassIsland {
                    id: leftIsland
                    x: 12
                    y: 5
                    height: 32
                    width: leftContent.implicitWidth + 22

                    Row {
                        id: leftContent
                        anchors.centerIn: parent
                        spacing: 10

                        Row {
                            id: workspaceRow
                            spacing: 5
                            ListModel { id: wsModel }
                            Process {
                                id: niriStream
                                command: ["niri", "msg", "-j", "event-stream"]
                                running: true
                                stdout: SplitParser {
                                    splitMarker: "\n"
                                    onRead: function(line) {
                                        if (!line || line.trim().length === 0) return
                                        try {
                                            var ev = JSON.parse(line)
                                            if (ev.WorkspacesChanged) {
                                                var list = ev.WorkspacesChanged.workspaces.filter(function(w) { return w.output === bar.outputName })
                                                list.sort(function(a, b) { return a.idx - b.idx })
                                                if (wsModel.count !== list.length) {
                                                    wsModel.clear()
                                                    for (var i = 0; i < list.length; ++i) {
                                                        wsModel.append({ wsId: list[i].id, idx: list[i].idx, wsName: list[i].name || "", focused: !!list[i].is_focused, active: !!list[i].is_active })
                                                    }
                                                } else {
                                                    for (var j = 0; j < list.length; ++j) {
                                                        wsModel.setProperty(j, "wsId", list[j].id)
                                                        wsModel.setProperty(j, "idx", list[j].idx)
                                                        wsModel.setProperty(j, "focused", !!list[j].is_focused)
                                                        wsModel.setProperty(j, "active", !!list[j].is_active)
                                                    }
                                                }
                                            } else if (ev.WorkspaceActivated) {
                                                var id = ev.WorkspaceActivated.id
                                                var foc = !!ev.WorkspaceActivated.focused
                                                var found = false
                                                for (var k = 0; k < wsModel.count; ++k) {
                                                    if (wsModel.get(k).wsId === id) found = true
                                                }
                                                if (found) {
                                                    for (var m = 0; m < wsModel.count; ++m) {
                                                        var isTarget = (wsModel.get(m).wsId === id)
                                                        wsModel.setProperty(m, "active", isTarget)
                                                        if (isTarget || foc) wsModel.setProperty(m, "focused", isTarget && foc)
                                                    }
                                                }
                                            } else if (ev.KeyboardLayoutsChanged) {
                                                var kl = ev.KeyboardLayoutsChanged.keyboard_layouts
                                                bar.kbNames = kl.names || []
                                                bar.kbIdx = kl.current_idx !== undefined ? kl.current_idx : 0
                                            } else if (ev.KeyboardLayoutSwitched) {
                                                bar.kbIdx = ev.KeyboardLayoutSwitched.idx
                                            }
                                        } catch (e) {}
                                    }
                                }
                            }
                            Repeater {
                                model: wsModel
                                delegate: Item {
                                    width: model.focused ? 23 : (model.active ? 14 : 9)
                                    height: 20
                                    Behavior on width { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: parent.width
                                        height: 6
                                        radius: 3
                                        color: model.focused ? (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor ? "#ffffff" : HibikiState.accentColor) : (model.active ? "#a0e2eefc" : "#667b8798")
                                        Behavior on color { ColorAnimation { duration: 150 } }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: bar.run(["niri", "msg", "action", "focus-workspace", String(model.wsName || model.idx)])
                                        onWheel: function(wheel) {
                                            if (wheel.angleDelta.y > 0)
                                                bar.run(["niri", "msg", "action", "focus-workspace-up"])
                                            else if (wheel.angleDelta.y < 0)
                                                bar.run(["niri", "msg", "action", "focus-workspace-down"])
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle { width: 1; height: 15; color: "#35e2eefc"; opacity: 0.65 }

                        Text {
                            width: Math.min(230, implicitWidth)
                            text: bar.state.focusedWindow || "Desktop"
                            color: "#e2eefc"
                            font.pixelSize: 11
                            font.family: "sans-serif"
                            elide: Text.ElideRight
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                MediaPill { anchors.left: leftIsland.right; anchors.leftMargin: 8; y: 5; height: 32; captureScreen: bar.screen; barRef: bar; anchorLeftItem: leftIsland }

                // CENTER — clock/date with distinct left/right mouse actions.
                GlassIsland {
                    id: clockIsland
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 5
                    height: 32
                    width: clockText.implicitWidth + 24
                    hovered: clockMa.containsMouse
                    pressed: clockMa.pressed

                    Text {
                        id: clockText
                        anchors.centerIn: parent
                        text: (bar.state.time || "--:--") + "  ·  " + (bar.state.date || "---, -- ---")
                        color: "#e2eefc"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        id: clockMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.LeftButton)
                                HibikiState.controlOpen = !HibikiState.controlOpen
                            else if (mouse.button === Qt.RightButton)
                                bar.run([bar.home + "/.local/bin/wall-carousel"])
                        }
                    }
                }

                // RIGHT — compact separate lenses.
                Row {
                    id: rightGroup
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    y: 5
                    height: 32
                    spacing: 6

                    // Keyboard layout
                    GlassIsland {
                        width: layoutText.implicitWidth + 20
                        height: 32
                        hovered: layMa.containsMouse
                        pressed: layMa.pressed

                        Text {
                            id: layoutText
                            anchors.centerIn: parent
                            text: bar.layoutLabel()
                            color: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor ? "#ffffff" : HibikiState.accentColor)
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: layMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: bar.run(["niri", "msg", "action", "switch-layout", "next"])
                        }
                    }

                    // Wi-Fi popover
                    GlassIsland {
                        width: 34
                        height: 32
                        hovered: wifiMa.containsMouse

                        Text {
                            anchors.centerIn: parent
                            text: "󰖩"
                            color: "#e2eefc"
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: 13
                        }
                        MouseArea {
                            id: wifiMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                HibikiState.controlOpen = false
                                HibikiState.notifOpen = false
                                HibikiState.activePopover = (HibikiState.activePopover === "wifi" ? "" : "wifi")
                            }
                        }
                    }

                    // Audio
                    GlassIsland {
                        id: audioIsland
                        width: audioRow.implicitWidth + 20
                        height: 32
                        hovered: audioMa.containsMouse
                        pressed: audioMa.pressed
                        Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                        Row {
                            id: audioRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                id: audioIcon
                                anchors.verticalCenter: parent.verticalCenter
                                text: bar.state.muted ? "󰖁" : ((bar.state.volume || 0) >= 50 ? "󰕾" : "󰖀")
                                color: bar.state.muted ? "#f38ba8" : (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor ? "#ffffff" : HibikiState.accentColor)
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 13
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: (bar.state.volume || 0) + "%"
                                color: bar.state.muted ? "#f38ba8" : "#e2eefc"
                                font.family: "Inter"
                                font.pixelSize: 11
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !!bar.state.micMuted
                                text: "󰍭"
                                color: "#f38ba8"
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 11
                            }
                        }
                        MouseArea {
                            id: audioMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onWheel: function(wheel) {
                                var step = wheel.angleDelta.y > 0 ? "+5%" : "-5%"
                                bar.run(["pactl", "set-sink-volume", "@DEFAULT_SINK@", step])
                            }
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.MiddleButton) {
                                    bar.run(["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"])
                                } else {
                                    HibikiState.controlOpen = false
                                    HibikiState.notifOpen = false
                                    HibikiState.activePopover = (HibikiState.activePopover === "audio" ? "" : "audio")
                                }
                            }
                        }
                    }

                    // Monitoring (no hover temps)
                    GlassIsland {
                        id: sensorIsland
                        width: sensorRow.implicitWidth + 20
                        height: 32
                        clip: true
                        hovered: sensorHover.containsMouse
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                        Row {
                            id: sensorRow
                            anchors.centerIn: parent
                            spacing: 8
                            Text { text: "CPU " + bar.state.cpu + "%"; color: "#e2eefc"; font.pixelSize: 10 }
                            Text { text: "GPU " + bar.state.gpu + "%"; color: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor ? "#ffffff" : HibikiState.accentColor); font.pixelSize: 10 }
                            Text { text: "RAM " + bar.state.ram + "%"; color: "#e2eefc"; font.pixelSize: 10 }
                        }
                        MouseArea {
                            id: sensorHover
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.NoButton
                        }
                    }

                    // Notifications
                    GlassIsland {
                        width: 34
                        height: 32
                        hovered: notifyMa.containsMouse
                        pressed: notifyMa.pressed

                        Item {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            Text {
                                anchors.centerIn: parent
                                text: "󰂚"
                                color: "#e2eefc"
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 13
                            }
                            Rectangle {
                                visible: (bar.state.notifications || 0) > 0
                                width: 6
                                height: 6
                                radius: 3
                                color: "#f38ba8"
                                anchors.top: parent.top
                                anchors.right: parent.right
                            }
                        }
                        MouseArea {
                            id: notifyMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.LeftButton) {
                                    HibikiState.controlOpen = false
                                    HibikiState.notifOpen = !HibikiState.notifOpen
                                } else if (mouse.button === Qt.RightButton) {
                                    HibikiState.dndEnabled = !HibikiState.dndEnabled
                                    HibikiState.saveState()
                                }
                            }
                        }
                    }

                GlassIsland {
                    width: 32; height: 32; captureScreen: bar.screen; hovered: capBarMa.containsMouse; pressed: capBarMa.pressed
                    Canvas {
                        anchors.centerIn: parent; width: 14; height: 14; property bool hov: capBarMa.containsMouse; onHovChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 14, 14); ctx.strokeStyle = hov ? HibikiState.accentColor : "#e2eefc"; ctx.lineWidth = 1.6; ctx.lineCap = "round"
                            ctx.beginPath(); ctx.moveTo(2, 5); ctx.lineTo(2, 2); ctx.lineTo(5, 2); ctx.moveTo(9, 2); ctx.lineTo(12, 2); ctx.lineTo(12, 5); ctx.moveTo(12, 9); ctx.lineTo(12, 12); ctx.lineTo(9, 12); ctx.moveTo(5, 12); ctx.lineTo(2, 12); ctx.lineTo(2, 9); ctx.stroke()
                            ctx.beginPath(); ctx.arc(7, 7, 1.8, 0, Math.PI * 2); ctx.stroke()
                        }
                    }
                    MouseArea {
                        id: capBarMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: function(m) { bar.run([m.button === Qt.RightButton ? "/home/hibiki/.local/bin/hibiki-pick" : (m.button === Qt.MiddleButton ? "/home/hibiki/.local/bin/hibiki-shot-edit" : "/home/hibiki/.local/bin/hibiki-shot")]) }
                    }
                }
                // POWER BUTTON — right of notifications
                GlassIsland {
                    width: 32
                    height: 32
                    captureScreen: bar.screen
                    hovered: pwrBarMa.containsMouse
                    pressed: pwrBarMa.pressed

                    Canvas {
                        anchors.centerIn: parent
                        width: 14; height: 14
                        property bool hov: pwrBarMa.containsMouse
                        onHovChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d"); ctx.clearRect(0, 0, 14, 14)
                            ctx.strokeStyle = hov ? "#f38ba8" : "#e2eefc"; ctx.lineWidth = 1.7; ctx.lineCap = "round"
                            ctx.beginPath(); ctx.arc(7, 7.5, 4.6, -Math.PI * 0.28, Math.PI * 1.28); ctx.stroke()
                            ctx.beginPath(); ctx.moveTo(7, 2); ctx.lineTo(7, 6.8); ctx.stroke()
                        }
                    }
                    MouseArea {
                        id: pwrBarMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            HibikiState.controlOpen = false
                            HibikiState.notifOpen = false
                            HibikiState.settingsOpen = false
                            HibikiState.launcherOpen = false
                            HibikiState.powerOpen = !HibikiState.powerOpen
                        }
                    }
                }
                }
            }
        }
    }

    ControlCenter {}
    CavaVisualizer {}
    DesktopWidgets {}
    HibikiLockscreen {}
    NotificationCenter {}
    BarPopovers {}
    SettingsWindow {}
    AppLauncher {}
    PowerOverlay {}
}
