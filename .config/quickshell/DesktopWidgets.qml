import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

Scope {
    id: root
    Process { id: niriWsProc }
    property bool wsSwitched: false
    property int savedWsIdx: -1

    // Проверяем: если на текущем воркспейсе НЕТ окон (он и так пустой), вообще не переключаем воркспейс!
    Process {
        id: checkWinProc
        command: ["python3", "-c", "import subprocess, json; ws = json.loads(subprocess.check_output(['niri', 'msg', '-j', 'workspaces'])); wins = json.loads(subprocess.check_output(['niri', 'msg', '-j', 'windows'])); foc = next((w for w in ws if w.get('is_focused')), None); has_w = any(x.get('workspace_id') == foc.get('id') for x in wins) if foc else False; print(json.dumps({'idx': foc.get('idx', 1) if foc else 1, 'has_w': has_w}))"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var info = JSON.parse(text)
                    root.savedWsIdx = info.idx
                    if (info.has_w) {
                        root.wsSwitched = true
                        niriWsProc.command = ["niri", "msg", "action", "focus-workspace", "99"]
                        niriWsProc.running = false; niriWsProc.running = true
                    }
                } catch (e) {}
            }
        }
    }

    Connections {
        target: HibikiState
        function onEditingWidgetIdChanged() {
            if (HibikiState.editingWidgetId !== "") {
                root.wsSwitched = false
                checkWinProc.running = false; checkWinProc.running = true
            } else if (root.wsSwitched) {
                root.wsSwitched = false
                if (root.savedWsIdx > 0) {
                    niriWsProc.command = ["niri", "msg", "action", "focus-workspace", String(root.savedWsIdx)]
                    niriWsProc.running = false; niriWsProc.running = true
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            property string scrName: screen ? screen.name : "DP-1"
            visible: HibikiState.editingWidgetId === "" && HibikiState.desktopWidgets.length > 0
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Repeater {
                model: HibikiState.desktopWidgets
                delegate: Item {
                    required property var modelData
                    visible: modelData.enabled && modelData.screen === scrName
                    x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                    property real bw: modelData.baseW || 260
                    property real bh: modelData.baseH || 130
                    Loader {
                        id: runLoader
                        width: bw; height: bh; transformOrigin: Item.TopLeft
                        scale: Math.min(parent.width / bw, parent.height / bh)
                        source: "file://" + modelData.source
                        onLoaded: {
                            if (runLoader.item && "hideBg" in runLoader.item) runLoader.item.hideBg = !!modelData.noBg
                            else if (runLoader.item && "color" in runLoader.item && modelData.noBg) {
                                runLoader.item.color = "transparent"
                                if ("border" in runLoader.item) runLoader.item.border.width = 0
                            }
                        }
                    }
                }
            }
        }
    }
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: edWin
            required property var modelData
            screen: modelData
            property string scrName: screen ? screen.name : "DP-1"
            visible: HibikiState.editingWidgetId !== ""
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            property var targetWidget: {
                for (var i = 0; i < HibikiState.desktopWidgets.length; i++)
                    if (HibikiState.desktopWidgets[i].id === HibikiState.editingWidgetId) return HibikiState.desktopWidgets[i]
                return null
            }
            property bool isTargetScreen: targetWidget && targetWidget.screen === scrName
            property bool snapCenterX: false
            property bool snapCenterY: false

            function finishEditing() {
                HibikiState.editingWidgetId = ""
                if (HibikiState.reopenSettingsAfterEdit) { HibikiState.reopenSettingsAfterEdit = false; HibikiState.settingsOpen = true }
            }
            Keys.onEscapePressed: finishEditing()

            Rectangle {
                anchors.fill: parent; color: "#440a0d14"
                Canvas {
                    anchors.fill: parent; visible: edWin.isTargetScreen
                    onPaint: {
                        var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height); ctx.strokeStyle = "rgba(255,255,255,0.06)"; ctx.lineWidth = 1
                        for (var x = 0; x < width; x += 20) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, height); ctx.stroke() }
                        for (var y = 0; y < height; y += 20) { ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke() }
                    }
                }
                Rectangle { visible: edWin.isTargetScreen && edWin.snapCenterX; x: Math.round(edWin.width / 2); y: 0; width: 1.5; height: edWin.height; color: HibikiState.accentColor }
                Rectangle { visible: edWin.isTargetScreen && edWin.snapCenterY; x: 0; y: Math.round(edWin.height / 2); width: edWin.width; height: 1.5; color: HibikiState.accentColor }
                Rectangle {
                    visible: !edWin.isTargetScreen && edWin.targetWidget !== null
                    anchors.centerIn: parent; width: mvL.implicitWidth + 32; height: 42; radius: 21; color: "#222834"; border.width: 1; border.color: HibikiState.accentColor
                    Text { id: mvL; anchors.centerIn: parent; text: "Перенести на " + edWin.scrName; color: "#ffffff"; font.pixelSize: 13; font.bold: true }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: HibikiState.updateWidgetLayout(edWin.targetWidget.id, edWin.scrName, 80, 90, edWin.targetWidget.w, edWin.targetWidget.h, edWin.targetWidget.noBg) }
                }
            }

            Repeater {
                model: HibikiState.desktopWidgets
                delegate: Item {
                    required property var modelData
                    visible: modelData.enabled && modelData.screen === edWin.scrName && modelData.id !== HibikiState.editingWidgetId
                    x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
                    property real bw: modelData.baseW || 260; property real bh: modelData.baseH || 130
                    opacity: 0.82
                    Loader {
                        id: sibL; width: bw; height: bh; transformOrigin: Item.TopLeft
                        scale: Math.min(parent.width / bw, parent.height / bh)
                        source: "file://" + modelData.source
                        onLoaded: if (sibL.item && "hideBg" in sibL.item) sibL.item.hideBg = !!modelData.noBg
                    }
                    Rectangle { visible: !modelData.noBg; anchors.fill: parent; radius: HibikiState.panelRadius; color: "transparent"; border.width: 1; border.color: "#55ffffff" }
                }
            }
            Item {
                id: dragBox
                visible: edWin.isTargetScreen && edWin.targetWidget !== null
                x: edWin.targetWidget ? edWin.targetWidget.x : 80
                y: edWin.targetWidget ? edWin.targetWidget.y : 90
                width: edWin.targetWidget ? edWin.targetWidget.w : 260
                height: edWin.targetWidget ? edWin.targetWidget.h : 130
                property real bw: edWin.targetWidget ? (edWin.targetWidget.baseW || 260) : 260
                property real bh: edWin.targetWidget ? (edWin.targetWidget.baseH || 130) : 130
                property bool localNoBg: edWin.targetWidget ? !!edWin.targetWidget.noBg : false

                function applyBgState() {
                    if (!edLoader.item) return
                    if ("hideBg" in edLoader.item) edLoader.item.hideBg = localNoBg
                    else if ("color" in edLoader.item) {
                        edLoader.item.color = localNoBg ? "transparent" : (HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : HibikiState.glassColor)
                        if ("border" in edLoader.item) edLoader.item.border.width = localNoBg ? 0 : 1
                    }
                }
                onLocalNoBgChanged: applyBgState()

                Loader {
                    id: edLoader; width: dragBox.bw; height: dragBox.bh; transformOrigin: Item.TopLeft
                    scale: Math.min(dragBox.width / dragBox.bw, dragBox.height / dragBox.bh)
                    source: edWin.targetWidget ? ("file://" + edWin.targetWidget.source) : ""
                    onLoaded: dragBox.applyBgState()
                }
                Rectangle { anchors.fill: parent; radius: HibikiState.panelRadius; color: "transparent"; border.width: 2; border.color: HibikiState.accentColor }

                MouseArea {
                    anchors.fill: parent; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    property real startMx: 0; property real startMy: 0; property real startBx: 0; property real startBy: 0
                    onPressed: (m) => { var p = mapToItem(edWin.contentItem, m.x, m.y); startMx = p.x; startMy = p.y; startBx = dragBox.x; startBy = dragBox.y }
                    onPositionChanged: (m) => {
                        if (!pressed) return
                        var p = mapToItem(edWin.contentItem, m.x, m.y)
                        var nx = Math.max(0, Math.min(edWin.width - dragBox.width, startBx + (p.x - startMx)))
                        var ny = Math.max(44, Math.min(edWin.height - dragBox.height, startBy + (p.y - startMy)))
                        var tCx = (edWin.width - dragBox.width) / 2; var tCy = (edWin.height - dragBox.height) / 2
                        if (Math.abs(nx - tCx) < 16) { nx = Math.round(tCx); edWin.snapCenterX = true } else { edWin.snapCenterX = false }
                        if (Math.abs(ny - tCy) < 16) { ny = Math.round(tCy); edWin.snapCenterY = true } else { edWin.snapCenterY = false }
                        dragBox.x = nx; dragBox.y = ny
                    }
                    onReleased: {
                        var sx = edWin.snapCenterX ? dragBox.x : Math.round(dragBox.x / 20) * 20
                        var sy = edWin.snapCenterY ? dragBox.y : Math.round(dragBox.y / 20) * 20
                        dragBox.x = sx; dragBox.y = sy; edWin.snapCenterX = false; edWin.snapCenterY = false
                        HibikiState.updateWidgetLayout(edWin.targetWidget.id, edWin.scrName, sx, sy, dragBox.width, dragBox.height, dragBox.localNoBg)
                    }
                }

                Rectangle {
                    z: 5; width: 22; height: 22; radius: 11
                    anchors { right: parent.right; bottom: parent.bottom; rightMargin: -6; bottomMargin: -6 }
                    color: HibikiState.accentColor; border.width: 2; border.color: "#10151e"
                    Text { anchors.centerIn: parent; text: "⤡"; color: "#10151e"; font.pixelSize: 12; font.bold: true }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.SizeFDiagCursor
                        property real sx: 0; property real sy: 0; property real sw: 0
                        onPressed: (m) => { var p = mapToItem(edWin.contentItem, m.x, m.y); sx = p.x; sy = p.y; sw = dragBox.width }
                        onPositionChanged: (m) => {
                            if (!pressed) return
                            var p = mapToItem(edWin.contentItem, m.x, m.y)
                            var nw = Math.max(140, Math.min(edWin.width - dragBox.x, sw + (p.x - sx)))
                            dragBox.width = nw; dragBox.height = Math.max(70, Math.round(nw * (dragBox.bh / Math.max(1, dragBox.bw))))
                        }
                        onReleased: {
                            var nw = Math.round(dragBox.width / 20) * 20; var nh = Math.round(dragBox.height / 20) * 20
                            dragBox.width = nw; dragBox.height = nh
                            HibikiState.updateWidgetLayout(edWin.targetWidget.id, edWin.scrName, dragBox.x, dragBox.y, nw, nh, dragBox.localNoBg)
                        }
                    }
                }
            }

            Rectangle {
                visible: edWin.isTargetScreen && edWin.targetWidget !== null
                anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 54 }
                height: 44; width: tr.implicitWidth + 24; radius: 22; color: "#e6141923"; border.width: 1; border.color: HibikiState.accentColor
                Row {
                    id: tr; anchors.centerIn: parent; spacing: 8
                    Rectangle {
                        height: 28; width: bgL.implicitWidth + 18; radius: 14
                        color: dragBox.localNoBg ? Qt.alpha(HibikiState.accentColor, 0.28) : "#1cffffff"
                        Text { id: bgL; anchors.centerIn: parent; text: dragBox.localNoBg ? "Фон: выкл" : "Фон: вкл"; color: "#ffffff"; font.pixelSize: 11; font.bold: dragBox.localNoBg }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { dragBox.localNoBg = !dragBox.localNoBg; HibikiState.updateWidgetLayout(edWin.targetWidget.id, edWin.scrName, dragBox.x, dragBox.y, dragBox.width, dragBox.height, dragBox.localNoBg) }
                        }
                    }
                    Rectangle {
                        height: 28; width: cntL.implicitWidth + 18; radius: 14; color: "#1cffffff"
                        Text { id: cntL; anchors.centerIn: parent; text: "По центру"; color: "#ffffff"; font.pixelSize: 11 }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var cx = Math.round((edWin.width - dragBox.width) / 2); var cy = Math.round((edWin.height - dragBox.height) / 2)
                                dragBox.x = cx; dragBox.y = cy
                                HibikiState.updateWidgetLayout(edWin.targetWidget.id, edWin.scrName, cx, cy, dragBox.width, dragBox.height, dragBox.localNoBg)
                            }
                        }
                    }
                    Rectangle {
                        height: 30; width: dnL.implicitWidth + 22; radius: 15; color: HibikiState.accentColor
                        Text { id: dnL; anchors.centerIn: parent; text: "✓ Готово"; color: "#10151e"; font.pixelSize: 12; font.bold: true }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: edWin.finishEditing() }
                    }
                }
            }
        }
    }
}
