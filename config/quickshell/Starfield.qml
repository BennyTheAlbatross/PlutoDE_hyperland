import QtQuick

Canvas {
    id: field

    property var config: ({})
    property var stars: []
    property var clouds: []
    property real elapsed: 0
    property double previousTime: 0

    readonly property bool effectEnabled: config.enabled !== false
    readonly property int starCount: Math.max(0, config.star_count || 180)
    readonly property real speed: Math.max(0.001, config.speed || 0.085)
    readonly property real trailLength: Math.max(0, config.trail_length || 0.020)
    readonly property real brightness: Math.max(0, Math.min(1, config.brightness || 0.78))
    readonly property int framesPerSecond: Math.max(1, config.frames_per_second || 30)
    readonly property real spawnRadius: Math.max(0.1, config.spawn_radius || 0.62)
    readonly property real centerDrift: Math.max(0, config.center_drift || 0.025)
    readonly property string primaryColor: config.star_color_primary || Theme.starPrimary
    readonly property string secondaryColor: config.star_color_secondary || Theme.starSecondary
    readonly property string accentColor: config.star_color_accent || Theme.starAccent
    readonly property real accentChance: Math.max(0, Math.min(1, config.accent_chance || 0.16))
    readonly property bool cloudsEnabled: config.clouds_enabled !== false
    readonly property int cloudCount: Math.max(0, config.cloud_count || 3)
    readonly property real cloudOpacity: Math.max(0, Math.min(0.15, config.cloud_opacity || 0.032))
    readonly property real cloudCycle: Math.max(8, config.cloud_cycle_seconds || 48)
    readonly property string cloudPrimary: config.cloud_color_primary || Theme.cloudPrimary
    readonly property string cloudSecondary: config.cloud_color_secondary || Theme.cloudSecondary

    function rgba(value, alpha) {
        // Both configured strings and theme colors are normalized by Qt.
        // Invalid transitional values must not abort the entire Canvas frame.
        const color = Qt.color(value || "#b8e7f2")
        return Qt.rgba(color.r, color.g, color.b, alpha).toString()
    }

    function makeStar(randomDepth) {
        const angle = Math.random() * Math.PI * 2
        const radius = Math.sqrt(Math.random()) * spawnRadius
        return {
            x: Math.cos(angle) * radius,
            y: Math.sin(angle) * radius,
            z: randomDepth ? 0.08 + Math.random() * 0.92 : 0.92 + Math.random() * 0.08,
            tone: 0.68 + Math.random() * 0.32,
            color: Math.random() < accentChance ? accentColor
                : (Math.random() < 0.22 ? secondaryColor : primaryColor)
        }
    }

    function makeCloud(index) {
        return {
            x: 0.12 + Math.random() * 0.76,
            y: 0.12 + Math.random() * 0.76,
            radius: 0.22 + Math.random() * 0.20,
            phase: Math.random() * Math.PI * 2,
            drift: 0.45 + Math.random() * 0.55,
            color: index % 2 === 0 ? cloudPrimary : cloudSecondary
        }
    }

    function rebuild() {
        const next = []
        for (let i = 0; i < starCount; ++i)
            next.push(makeStar(true))
        stars = next
        const nextClouds = []
        for (let i = 0; i < cloudCount; ++i)
            nextClouds.push(makeCloud(i))
        clouds = nextClouds
        elapsed = 0
        previousTime = Date.now()
        requestPaint()
    }

    function advance() {
        if (!effectEnabled)
            return

        const now = Date.now()
        const dt = previousTime > 0 ? Math.min((now - previousTime) / 1000, 0.1) : 0
        previousTime = now
        elapsed += dt

        for (let i = 0; i < stars.length; ++i) {
            stars[i].z -= speed * dt
            if (stars[i].z <= 0.035)
                stars[i] = makeStar(false)
        }
        requestPaint()
    }

    onPrimaryColorChanged: rebuild()
    onSecondaryColorChanged: rebuild()
    onAccentColorChanged: rebuild()
    onCloudPrimaryChanged: rebuild()
    onCloudSecondaryChanged: rebuild()
    onStarCountChanged: rebuild()
    onCloudCountChanged: rebuild()
    Component.onCompleted: rebuild()

    Timer {
        interval: Math.max(1, Math.round(1000 / field.framesPerSecond))
        repeat: true
        running: field.visible && field.effectEnabled
        onTriggered: field.advance()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        if (!effectEnabled || width <= 0 || height <= 0)
            return

        const cx = width * (0.5 + Math.sin(elapsed * 0.11) * centerDrift)
        const cy = height * (0.5 + Math.cos(elapsed * 0.09) * centerDrift)
        const scale = Math.min(width, height) * 0.82

        if (cloudsEnabled) {
            for (let i = 0; i < clouds.length; ++i) {
                const cloud = clouds[i]
                const phase = elapsed * (Math.PI * 2 / cloudCycle) * cloud.drift + cloud.phase
                const bloom = 0.28 + (Math.sin(phase) + 1) * 0.36
                const driftX = Math.sin(phase * 0.37) * width * 0.025
                const driftY = Math.cos(phase * 0.29) * height * 0.025
                const x = cloud.x * width + driftX
                const y = cloud.y * height + driftY
                const radius = cloud.radius * Math.max(width, height) * (0.88 + bloom * 0.16)
                const gradient = ctx.createRadialGradient(x, y, 0, x, y, radius)
                gradient.addColorStop(0, rgba(cloud.color, cloudOpacity * bloom))
                gradient.addColorStop(0.42, rgba(cloud.color, cloudOpacity * bloom * 0.42))
                gradient.addColorStop(1, rgba(cloud.color, 0))
                ctx.fillStyle = gradient
                ctx.fillRect(x - radius, y - radius, radius * 2, radius * 2)
            }
        }

        ctx.lineCap = "round"
        for (let i = 0; i < stars.length; ++i) {
            const star = stars[i]
            const previousZ = Math.min(1, star.z + trailLength)
            const x = cx + star.x * scale / star.z
            const y = cy + star.y * scale / star.z
            const oldX = cx + star.x * scale / previousZ
            const oldY = cy + star.y * scale / previousZ

            if (x < -20 || x > width + 20 || y < -20 || y > height + 20) {
                stars[i] = makeStar(false)
                continue
            }

            const proximity = Math.max(0.12, 1 - star.z)
            const alpha = Math.min(1, brightness * star.tone * (0.28 + proximity * 0.85))
            ctx.strokeStyle = rgba(star.color, alpha)
            ctx.lineWidth = 0.45 + proximity * 1.65
            ctx.beginPath()
            ctx.moveTo(oldX, oldY)
            ctx.lineTo(x, y)
            ctx.stroke()
        }
    }
}
