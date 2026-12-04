import QtQuick 2.15

Canvas {
    id: field
    property var stars: []
    property var clouds: []
    property real elapsed: 0
    property double previousTime: 0

    property int starCount: Number(config.starCount) || 90
    property real speed: Number(config.speed) || 0.018
    property real trailLength: Number(config.trailLength) || 0.008
    property real brightness: Number(config.brightness) || 0.64
    property int framesPerSecond: Number(config.framesPerSecond) || 30
    property string primaryColor: config.starColorPrimary || "#dcecff"
    property string secondaryColor: config.starColorSecondary || "#fff0cf"
    property string accentColor: config.starColorAccent || "#c9d1ff"
    property real accentChance: Number(config.accentChance) || 0.16
    property int cloudCount: Number(config.cloudCount) || 3
    property real cloudOpacity: Number(config.cloudOpacity) || 0.032
    property real cloudCycle: Number(config.cloudCycleSeconds) || 48
    property string cloudPrimary: config.cloudColorPrimary || "#063d52"
    property string cloudSecondary: config.cloudColorSecondary || "#25184d"

    function rgb(hex) {
        var value = String(hex).replace("#", "")
        return { r: parseInt(value.slice(0, 2), 16), g: parseInt(value.slice(2, 4), 16), b: parseInt(value.slice(4, 6), 16) }
    }
    function rgba(hex, alpha) {
        var color = rgb(hex)
        return "rgba(" + color.r + "," + color.g + "," + color.b + "," + alpha + ")"
    }
    function makeStar(randomDepth) {
        var angle = Math.random() * Math.PI * 2
        var radius = Math.sqrt(Math.random()) * 0.62
        return {
            x: Math.cos(angle) * radius,
            y: Math.sin(angle) * radius,
            z: randomDepth ? 0.08 + Math.random() * 0.92 : 0.92 + Math.random() * 0.08,
            tone: 0.68 + Math.random() * 0.32,
            color: Math.random() < accentChance ? accentColor : (Math.random() < 0.22 ? secondaryColor : primaryColor)
        }
    }
    function rebuild() {
        var nextStars = []
        var nextClouds = []
        for (var i = 0; i < starCount; ++i) nextStars.push(makeStar(true))
        for (var j = 0; j < cloudCount; ++j) nextClouds.push({
            x: 0.12 + Math.random() * 0.76, y: 0.12 + Math.random() * 0.76,
            radius: 0.22 + Math.random() * 0.20, phase: Math.random() * Math.PI * 2,
            drift: 0.45 + Math.random() * 0.55, color: j % 2 === 0 ? cloudPrimary : cloudSecondary
        })
        stars = nextStars; clouds = nextClouds; previousTime = Date.now(); requestPaint()
    }
    function advance() {
        var now = Date.now()
        var dt = previousTime > 0 ? Math.min((now - previousTime) / 1000, 0.1) : 0
        previousTime = now; elapsed += dt
        for (var i = 0; i < stars.length; ++i) {
            stars[i].z -= speed * dt
            if (stars[i].z <= 0.035) stars[i] = makeStar(false)
        }
        requestPaint()
    }
    Component.onCompleted: rebuild()
    Timer { interval: Math.max(1, Math.round(1000 / field.framesPerSecond)); repeat: true; running: true; onTriggered: field.advance() }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset(); ctx.clearRect(0, 0, width, height)
        var cx = width * (0.5 + Math.sin(elapsed * 0.11) * 0.025)
        var cy = height * (0.5 + Math.cos(elapsed * 0.09) * 0.025)
        var scale = Math.min(width, height) * 0.82
        for (var c = 0; c < clouds.length; ++c) {
            var cloud = clouds[c]
            var phase = elapsed * (Math.PI * 2 / cloudCycle) * cloud.drift + cloud.phase
            var bloom = 0.28 + (Math.sin(phase) + 1) * 0.36
            var x = cloud.x * width + Math.sin(phase * 0.37) * width * 0.025
            var y = cloud.y * height + Math.cos(phase * 0.29) * height * 0.025
            var radius = cloud.radius * Math.max(width, height) * (0.88 + bloom * 0.16)
            var gradient = ctx.createRadialGradient(x, y, 0, x, y, radius)
            gradient.addColorStop(0, rgba(cloud.color, cloudOpacity * bloom))
            gradient.addColorStop(0.42, rgba(cloud.color, cloudOpacity * bloom * 0.42))
            gradient.addColorStop(1, rgba(cloud.color, 0))
            ctx.fillStyle = gradient; ctx.fillRect(x - radius, y - radius, radius * 2, radius * 2)
        }
        ctx.lineCap = "round"
        for (var i = 0; i < stars.length; ++i) {
            var star = stars[i]
            var oldZ = Math.min(1, star.z + trailLength)
            var sx = cx + star.x * scale / star.z; var sy = cy + star.y * scale / star.z
            var ox = cx + star.x * scale / oldZ; var oy = cy + star.y * scale / oldZ
            if (sx < -20 || sx > width + 20 || sy < -20 || sy > height + 20) { stars[i] = makeStar(false); continue }
            var proximity = Math.max(0.12, 1 - star.z)
            var alpha = Math.min(1, brightness * star.tone * (0.28 + proximity * 0.85))
            ctx.strokeStyle = rgba(star.color, alpha); ctx.lineWidth = 0.45 + proximity * 1.65
            ctx.beginPath(); ctx.moveTo(ox, oy); ctx.lineTo(sx, sy); ctx.stroke()
        }
    }
}
