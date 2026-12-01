import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: root
    property int selectedIndex: 0
    property var actions: [
        { id: "lock", title: "Блокировка", sub: "Заблокировать экран", key: "L", accent: "#89dceb", cmd: ["qs", "ipc", "call", "lockscreen", "lock"] },
        { id: "sleep", title: "Сон", sub: "Энергосбережение", key: "S", accent: "#cba6f7", cmd: ["systemctl", "suspend"] },
        { id: "reboot", title: "Перезагрузка", sub: "Перезапустить ПК", key: "R", accent: "#fab387", cmd: ["systemctl", "reboot"] },
        { id: "poweroff", title: "Выключение", sub: "Завершить работу", key: "P", accent: "#f38ba8", cmd: ["systemctl", "poweroff"] },
        { id: "logout", title: "Выход из Niri", sub: "Завершить сессию", key: "E", accent: "#a6e3a1", cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"] }
    ]

    function triggerAction(idx) {
        var act = actions[idx]
        if (!act) return
        HibikiState.powerOpen = false
        actProc.command = act.cmd
        actProc.running = false
        actProc.running = true
    }

    Process { id: actProc }

    IpcHandler {
        target: "power"
        function toggle(): void {
            HibikiState.controlOpen = false; HibikiState.notifOpen = false; HibikiState.settingsOpen = false; HibikiState.launcherOpen = false
            root.selectedIndex = 0
            HibikiState.powerOpen = !HibikiState.powerOpen
        }
        function open(): void {
            HibikiState.controlOpen = false; HibikiState.notifOpen = false; HibikiState.settingsOpen = false; HibikiState.launcherOpen = false
            root.selectedIndex = 0
            HibikiState.powerOpen = true
        }
        function close(): void { HibikiState.powerOpen = false }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: pWin
            required property var modelData
            screen: modelData
            property string scrName: screen ? screen.name : "DP-1"
            property bool isTarget: scrName === HibikiState.activeOutput
            property real openProg: (HibikiState.powerOpen && isTarget) ? 1.0 : 0.0
            Behavior on openProg { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            visible: isTarget && (HibikiState.powerOpen || openProg > 0.01)
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            onVisibleChanged: {
                if (visible) {
                    HibikiState.captureScreen(scrName)
                    keyCatch.forceActiveFocus()
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "#72070a10"
                opacity: pWin.openProg
                MouseArea { anchors.fill: parent; onClicked: HibikiState.powerOpen = false }
            }

            Item {
                id: keyCatch
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: HibikiState.powerOpen = false
                Keys.onLeftPressed: root.selectedIndex = (root.selectedIndex - 1 + root.actions.length) % root.actions.length
                Keys.onRightPressed: root.selectedIndex = (root.selectedIndex + 1) % root.actions.length
                Keys.onReturnPressed: root.triggerAction(root.selectedIndex)
                Keys.onEnterPressed: root.triggerAction(root.selectedIndex)
                Keys.onPressed: (ev) => {
                    if (ev.key === Qt.Key_L) root.triggerAction(0)
                    else if (ev.key === Qt.Key_S) root.triggerAction(1)
                    else if (ev.key === Qt.Key_R) root.triggerAction(2)
                    else if (ev.key === Qt.Key_P) root.triggerAction(3)
                    else if (ev.key === Qt.Key_E) root.triggerAction(4)
                }
            }
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 22
                opacity: pWin.openProg
                scale: 0.88 + pWin.openProg * 0.12
                transform: Translate { y: (1.0 - pWin.openProg) * 26 }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Управление питанием и сессией"
                    color: "#eef6ff"; font.pixelSize: 20; font.bold: true
                }

                Row {
                    id: pCardsRow
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 16

                    Repeater {
                        model: root.actions
                        delegate: Rectangle {
                            id: pCard
                            required property var modelData
                            required property int index
                            property bool isSel: root.selectedIndex === index || cMa.containsMouse
                            property color cardAccent: (HibikiState.uiTheme === "liquid" && !HibikiState.liquidAdaptColor) ? "#ffffff" : modelData.accent

                            width: 168; height: 196
                            radius: HibikiState.uiTheme === "m3" ? 22 : 28
                            color: "transparent"
                            border.width: isSel ? 1.8 : 1
                            border.color: isSel ? cardAccent : "#44ffffff"
                            clip: true

                            IceShaderLayer {
                                cornerRadius: pCard.radius
                                intensity: pCard.isSel ? 0.95 : 0.72
                                topBarOffset: 0
                                customBaseColor: HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : (HibikiState.uiTheme === "liquid" ? "#1e141c2a" : "#36162030")
                                screenName: pWin.scrName
                                screenPos: Qt.point(
                                    (pWin.width - pCardsRow.width) / 2 + pCard.x,
                                    (pWin.height - pCard.height) / 2
                                )
                            }
                            scale: isSel ? 1.05 : 1.0

                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
                            Behavior on border.color { ColorAnimation { duration: 160 } }

                            // Объёмный стеклянный блик и 3D-фаска толщины стекла
                            Rectangle {
                                anchors.fill: parent; radius: parent.radius
                                visible: HibikiState.uiTheme !== "m3"
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: pCard.isSel ? Qt.alpha(pCard.cardAccent, 0.28) : "#30ffffff" }
                                    GradientStop { position: 0.35; color: "#08ffffff" }
                                    GradientStop { position: 0.78; color: "transparent" }
                                    GradientStop { position: 1.0; color: "#2805080e" }
                                }
                            }
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 1.5; radius: Math.max(4, parent.radius - 1.5)
                                color: "transparent"
                                visible: HibikiState.uiTheme !== "m3"
                                border.width: 1
                                border.color: pCard.isSel ? Qt.alpha(pCard.cardAccent, 0.55) : "#26ffffff"
                            }

                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 16; spacing: 10
                                Rectangle {
                                    Layout.alignment: Qt.AlignRight
                                    width: 24; height: 24; radius: 8
                                    color: pCard.isSel ? Qt.alpha(pCard.cardAccent, 0.25) : "#18ffffff"
                                    border.width: 1; border.color: pCard.isSel ? pCard.cardAccent : "#33ffffff"
                                    Text { anchors.centerIn: parent; text: pCard.modelData.key; color: pCard.isSel ? "#ffffff" : "#98a8b8"; font.pixelSize: 11; font.bold: true }
                                }
                                Item { Layout.fillHeight: true }
                                Canvas {
                                    Layout.alignment: Qt.AlignHCenter; width: 42; height: 42
                                    property bool act: pCard.isSel; onActChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.clearRect(0, 0, 42, 42)
                                        ctx.strokeStyle = pCard.isSel ? pCard.cardAccent : "#dce8f5"; ctx.lineWidth = 2.6; ctx.lineCap = "round"; ctx.lineJoin = "round"
                                        var k = pCard.modelData.id
                                        if (k === "lock") { ctx.strokeRect(11, 19, 20, 15); ctx.beginPath(); ctx.arc(21, 19, 6.5, Math.PI, 0); ctx.stroke() }
                                        else if (k === "sleep") { ctx.beginPath(); ctx.arc(23, 21, 12, Math.PI * 0.62, Math.PI * 1.88); ctx.stroke() }
                                        else if (k === "reboot") { ctx.beginPath(); ctx.arc(21, 21, 12, 0.35, Math.PI * 1.78); ctx.stroke(); ctx.beginPath(); ctx.moveTo(29, 9); ctx.lineTo(33, 15); ctx.lineTo(26, 16); ctx.stroke() }
                                        else if (k === "poweroff") { ctx.beginPath(); ctx.arc(21, 22, 12, -Math.PI * 0.28, Math.PI * 1.28); ctx.stroke(); ctx.beginPath(); ctx.moveTo(21, 8); ctx.lineTo(21, 20); ctx.stroke() }
                                        else if (k === "logout") { ctx.beginPath(); ctx.moveTo(20, 9); ctx.lineTo(10, 9); ctx.lineTo(10, 33); ctx.lineTo(20, 33); ctx.stroke(); ctx.beginPath(); ctx.moveTo(18, 21); ctx.lineTo(33, 21); ctx.moveTo(27, 15); ctx.lineTo(33, 21); ctx.lineTo(27, 27); ctx.stroke() }
                                    }
                                }
                                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: pCard.modelData.title; color: "#ffffff"; font.pixelSize: 14; font.bold: true }
                                Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: pCard.modelData.sub; color: "#98a8b8"; font.pixelSize: 11 }
                                Item { Layout.fillHeight: true }
                            }

                            MouseArea {
                                id: cMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onEntered: root.selectedIndex = pCard.index
                                onClicked: root.triggerAction(pCard.index)
                            }
                        }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "← → выбор   •   Enter подтвердить   •   L / S / R / P / E быстрый запуск   •   Esc закрыть"
                    color: "#8fa3b8"; font.pixelSize: 11
                }
            }
        }
    }
}
