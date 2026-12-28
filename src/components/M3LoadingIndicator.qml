import QtQuick
import ".."

// Material Design 3 Expressive Loading Indicator
// (https://m3.material.io/components/loading-indicator/overview)
// Morphs through a 7-shape Material 3 cycle with spring-like motion.
// Stops all timers/repaints when `active` is false so idle battery usage is zero.
Item {
    id: root

    property bool active: false
    property bool contained: false
    property int size: 44
    property int indicatorSize: 30
    property color activeColor: contained ? Theme.on_primary_container : Theme.primary
    property color containerColor: Theme.primaryContainer

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    property real morphPhase: 0
    property real spinAngle: 0

    // Optional rounded/circular container behind the morphing shape
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.containerColor
        visible: root.contained
    }

    NumberAnimation {
        id: morphAnim
        target: root
        property: "morphPhase"
        from: 0
        to: 7
        duration: 4200
        loops: Animation.Infinite
        running: root.active && root.visible
        easing.type: Easing.Linear
    }

    NumberAnimation {
        id: spinAnim
        target: root
        property: "spinAngle"
        from: 0
        to: Math.PI * 2
        duration: 2800
        loops: Animation.Infinite
        running: root.active && root.visible
        easing.type: Easing.Linear
    }

    onMorphPhaseChanged: {
        if (root.active && root.visible)
            canvas.requestPaint()
    }
    onSpinAngleChanged: {
        if (root.active && root.visible)
            canvas.requestPaint()
    }
    onActiveChanged: {
        if (active)
            canvas.requestPaint()
    }
    onActiveColorChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.centerIn: parent
        width: root.indicatorSize
        height: root.indicatorSize
        antialiasing: true
        renderTarget: Canvas.FramebufferObject

        // Polar radius functions for the 7 Material 3 Expressive shapes
        function polygonRadius(theta, sides, roundness) {
            const sector = (Math.PI * 2) / sides
            const local = ((theta % sector) + sector) % sector - sector * 0.5
            const raw = Math.cos(Math.PI / sides) / Math.max(0.001, Math.cos(local))
            return raw * (1 - roundness) + roundness
        }

        function shapeRadius(shapeIdx, theta) {
            switch (shapeIdx % 7) {
            case 0:
                // Soft burst (8-lobe gentle wave)
                return 0.84 + 0.14 * Math.cos(8 * theta)
            case 1:
                // Cookie / scallop (9-lobe rounded)
                return 0.86 + 0.11 * Math.cos(9 * theta)
            case 2:
                // Soft pentagon
                return 0.90 * polygonRadius(theta, 5, 0.58)
            case 3:
                // Rounded pill / oval
                return 0.86 + 0.16 * Math.cos(2 * theta)
            case 4:
                // Clover / sunny (4-lobe soft)
                return 0.80 + 0.18 * Math.cos(4 * theta)
            case 5:
                // Squircle (4-sided rounded)
                return 0.92 * polygonRadius(theta, 4, 0.62)
            case 6:
            default:
                // Soft triangle / 3-lobe rounded
                return 0.86 + 0.12 * Math.cos(3 * theta)
            }
        }

        // Smooth expressive ease-in-out with slight spring-like overshoot at the morph midpoint
        function easeMorph(t) {
            const x = Math.max(0, Math.min(1, t))
            if (x < 0.25)
                return 0
            const u = (x - 0.25) / 0.75
            // Subtle back-out overshoot tuned for organic M3 Expressive morphing
            const c1 = 1.25
            const c3 = c1 + 1
            return 1 + c3 * Math.pow(u - 1, 3) + c1 * Math.pow(u - 1, 2)
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()

            const cx = width * 0.5
            const cy = height * 0.5
            const baseR = Math.min(width, height) * 0.44

            const idxA = Math.floor(root.morphPhase) % 7
            const idxB = (idxA + 1) % 7
            const frac = root.morphPhase - Math.floor(root.morphPhase)
            const mix = easeMorph(frac)

            const samples = 72
            ctx.beginPath()
            for (let i = 0; i <= samples; i++) {
                const theta = (i / samples) * Math.PI * 2
                const rA = shapeRadius(idxA, theta)
                const rB = shapeRadius(idxB, theta)
                const r = (rA + (rB - rA) * mix) * baseR
                const a = theta + root.spinAngle
                const x = cx + Math.cos(a) * r
                const y = cy + Math.sin(a) * r
                if (i === 0)
                    ctx.moveTo(x, y)
                else
                    ctx.lineTo(x, y)
            }
            ctx.closePath()
            ctx.fillStyle = root.activeColor
            ctx.fill()
        }
    }
}
