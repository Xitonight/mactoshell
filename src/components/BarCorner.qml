import QtQuick

// Concave (outward) rounded corner fillet anchored directly beneath a solid bar edge.
// Uses a 1px top overlap so the 1px hairline border joins the bar's bottom divider seamlessly.
Canvas {
    id: root

    property color fillColor: "transparent"
    property color borderColor: "transparent"
    property int radius: 16
    property bool mirrorX: false

    width: radius
    height: radius + 1

    onFillColorChanged: requestPaint()
    onBorderColorChanged: requestPaint()
    onRadiusChanged: requestPaint()
    onMirrorXChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        const r = root.radius;
        ctx.reset();
        if (r <= 0)
            return;

        ctx.save();
        if (root.mirrorX) {
            ctx.translate(width, 0);
            ctx.scale(-1, 1);
        }

        // Fill the concave corner fillet plus a 1px overlap strip along the top edge
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.lineTo(r, 0);
        ctx.lineTo(r, 1);
        ctx.arc(r, r + 1, r, -Math.PI / 2, Math.PI, true);
        ctx.closePath();
        ctx.fillStyle = root.fillColor;
        ctx.fill();

        // Stroke the 1px inner curve aligned with the bar's bottom hairline (y = 0..1)
        if (root.borderColor.a > 0) {
            ctx.beginPath();
            ctx.arc(r, r + 1, r + 0.5, -Math.PI / 2, Math.PI, true);
            ctx.strokeStyle = root.borderColor;
            ctx.lineWidth = 1;
            ctx.stroke();
        }

        ctx.restore();
    }
}
