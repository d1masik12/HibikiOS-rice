import ".."
import QtQuick

Rectangle {
    property string widgetTitle: "Кольца системы"
    property string widgetDesc: "Нагрузка CPU, GPU и RAM в реальном времени"
    property int defaultW: 300
    property bool hideBg: false
    property int defaultH: 135

    radius: HibikiState.panelRadius
    color: hideBg ? "transparent" : (HibikiState.uiTheme === "m3" ? HibikiState.m3Surface : HibikiState.glassColor)
    border.width: hideBg ? 0 : 1
    border.color: HibikiState.uiTheme === "m3" ? Qt.alpha(HibikiState.accentColor, 0.28) : "#55ffffff"
    clip: true

    Rectangle {
        anchors.fill: parent; radius: parent.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: hideBg ? "transparent" : HibikiState.specularTop }
            GradientStop { position: 0.45; color: "#00000000" }
        }
    }

    property int cpuVal: HibikiState.stats ? HibikiState.stats.cpu : 0
    property int gpuVal: HibikiState.stats ? HibikiState.stats.gpu : 0
    property int ramVal: HibikiState.stats ? HibikiState.stats.ram : 0

    onCpuValChanged: ringCvs.requestPaint()
    onGpuValChanged: ringCvs.requestPaint()
    onRamValChanged: ringCvs.requestPaint()
    onWidthChanged: ringCvs.requestPaint()
    onHeightChanged: ringCvs.requestPaint()

    Canvas {
        id: ringCvs; anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d"); ctx.clearRect(0, 0, width, height)
            var items = [
                { label: "CPU", val: cpuVal, col: HibikiState.accentColor },
                { label: "GPU", val: gpuVal, col: HibikiState.accentAltColor },
                { label: "RAM", val: ramVal, col: Qt.lighter(HibikiState.accentColor, 1.32) }
            ]
            var step = width / 3
            var r = Math.max(20, Math.min(34, Math.min(step * 0.34, height * 0.28)))
            for (var i = 0; i < 3; i++) {
                var cx = step * (i + 0.5); var cy = height * 0.43
                ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.lineWidth = 6.5; ctx.strokeStyle = "rgba(255,255,255,0.10)"; ctx.stroke()
                var endA = -Math.PI / 2 + Math.PI * 2 * (items[i].val / 100.0)
                ctx.beginPath(); ctx.arc(cx, cy, r, -Math.PI / 2, endA); ctx.lineWidth = 6.5; ctx.lineCap = "round"; ctx.strokeStyle = items[i].col; ctx.stroke()
                ctx.fillStyle = "#ffffff"; ctx.font = "bold 13px sans-serif"; ctx.textAlign = "center"; ctx.fillText(items[i].val + "%", cx, cy + 5)
                ctx.fillStyle = "#a8b8c8"; ctx.font = "bold 11px sans-serif"; ctx.fillText(items[i].label, cx, cy + r + 18)
            }
        }
    }
}
