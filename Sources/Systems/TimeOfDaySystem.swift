import Foundation
import UIKit
import simd

struct SkyKeyframe {
    let hour: Float
    let skyZenith: SIMD3<Float>
    let skyMid: SIMD3<Float>
    let skyHorizon: SIMD3<Float>
    let sunColor: SIMD3<Float>
    let ambient: SIMD3<Float>
    let fog: SIMD3<Float>
    let cloudLit: SIMD3<Float>
    let fogStart: Float
    let fogEnd: Float
    let sunIntensity: Float
    let starAlpha: Float
    let navLight: Float
}

final class TimeOfDaySystem {
    private static let keyframes: [SkyKeyframe] = [
        SkyKeyframe(
            hour: 0.0,
            skyZenith: SIMD3(0.015, 0.030, 0.078),
            skyMid: SIMD3(0.035, 0.065, 0.145),
            skyHorizon: SIMD3(0.065, 0.105, 0.205),
            sunColor: SIMD3(0.56, 0.68, 0.92),
            ambient: SIMD3(0.14, 0.18, 0.28),
            fog: SIMD3(0.055, 0.088, 0.165),
            cloudLit: SIMD3(0.28, 0.35, 0.50),
            fogStart: 90.0, fogEnd: 520.0, sunIntensity: 0.24, starAlpha: 1.0, navLight: 1.0
        ),
        SkyKeyframe(
            hour: 4.5,
            skyZenith: SIMD3(0.025, 0.045, 0.105),
            skyMid: SIMD3(0.065, 0.095, 0.185),
            skyHorizon: SIMD3(0.165, 0.155, 0.245),
            sunColor: SIMD3(0.68, 0.72, 0.88),
            ambient: SIMD3(0.16, 0.20, 0.30),
            fog: SIMD3(0.110, 0.135, 0.220),
            cloudLit: SIMD3(0.36, 0.40, 0.52),
            fogStart: 95.0, fogEnd: 510.0, sunIntensity: 0.30, starAlpha: 0.85, navLight: 0.95
        ),
        SkyKeyframe(
            hour: 6.2,
            skyZenith: SIMD3(0.120, 0.260, 0.520),
            skyMid: SIMD3(0.420, 0.580, 0.780),
            skyHorizon: SIMD3(0.980, 0.760, 0.520),
            sunColor: SIMD3(1.00, 0.84, 0.58),
            ambient: SIMD3(0.46, 0.44, 0.46),
            fog: SIMD3(0.820, 0.740, 0.660),
            cloudLit: SIMD3(1.00, 0.91, 0.78),
            fogStart: 95.0, fogEnd: 560.0, sunIntensity: 0.88, starAlpha: 0.10, navLight: 0.35
        ),
        SkyKeyframe(
            hour: 9.0,
            skyZenith: SIMD3(0.125, 0.380, 0.740),
            skyMid: SIMD3(0.400, 0.680, 0.920),
            skyHorizon: SIMD3(0.860, 0.880, 0.860),
            sunColor: SIMD3(1.00, 0.95, 0.84),
            ambient: SIMD3(0.54, 0.60, 0.68),
            fog: SIMD3(0.750, 0.830, 0.910),
            cloudLit: SIMD3(0.99, 0.98, 0.96),
            fogStart: 120.0, fogEnd: 650.0, sunIntensity: 1.05, starAlpha: 0.0, navLight: 0.05
        ),
        SkyKeyframe(
            hour: 12.5,
            skyZenith: SIMD3(0.085, 0.360, 0.760),
            skyMid: SIMD3(0.280, 0.620, 0.920),
            skyHorizon: SIMD3(0.740, 0.870, 0.970),
            sunColor: SIMD3(1.00, 0.98, 0.93),
            ambient: SIMD3(0.58, 0.66, 0.76),
            fog: SIMD3(0.710, 0.830, 0.940),
            cloudLit: SIMD3(1.00, 1.00, 1.00),
            fogStart: 155.0, fogEnd: 740.0, sunIntensity: 1.18, starAlpha: 0.0, navLight: 0.0
        ),
        SkyKeyframe(
            hour: 17.4,
            skyZenith: SIMD3(0.120, 0.210, 0.420),
            skyMid: SIMD3(0.480, 0.340, 0.320),
            skyHorizon: SIMD3(0.990, 0.540, 0.200),
            sunColor: SIMD3(1.00, 0.62, 0.26),
            ambient: SIMD3(0.44, 0.32, 0.28),
            fog: SIMD3(0.840, 0.520, 0.320),
            cloudLit: SIMD3(1.00, 0.74, 0.42),
            fogStart: 95.0, fogEnd: 560.0, sunIntensity: 0.96, starAlpha: 0.08, navLight: 0.55
        ),
        SkyKeyframe(
            hour: 19.2,
            skyZenith: SIMD3(0.030, 0.052, 0.132),
            skyMid: SIMD3(0.090, 0.105, 0.210),
            skyHorizon: SIMD3(0.280, 0.170, 0.185),
            sunColor: SIMD3(0.66, 0.66, 0.84),
            ambient: SIMD3(0.18, 0.19, 0.28),
            fog: SIMD3(0.125, 0.132, 0.212),
            cloudLit: SIMD3(0.36, 0.36, 0.46),
            fogStart: 90.0, fogEnd: 520.0, sunIntensity: 0.30, starAlpha: 0.76, navLight: 0.92
        ),
        SkyKeyframe(
            hour: 24.0,
            skyZenith: SIMD3(0.015, 0.030, 0.078),
            skyMid: SIMD3(0.035, 0.065, 0.145),
            skyHorizon: SIMD3(0.065, 0.105, 0.205),
            sunColor: SIMD3(0.56, 0.68, 0.92),
            ambient: SIMD3(0.14, 0.18, 0.28),
            fog: SIMD3(0.055, 0.088, 0.165),
            cloudLit: SIMD3(0.28, 0.35, 0.50),
            fogStart: 90.0, fogEnd: 520.0, sunIntensity: 0.24, starAlpha: 1.0, navLight: 1.0
        )
    ]

    private(set) var state = TimeOfDayState()

    init() {
        update(dt: 1.0, immediate: true)
    }

    func update(dt: Float, immediate: Bool = false) {
        let localHours = currentDeviceLocalHours()
        let blend: Float = immediate ? 1.0 : min(max(dt * 1.8, 0.02), 1.0)
        sample(hours: localHours, blend: blend)
    }

    private func currentDeviceLocalHours() -> Float {
        let now = Date()
        var calendar = Calendar.current
        if TimeZone.current.identifier == "Asia/Karachi",
           let pkt = TimeZone(identifier: "Asia/Karachi") {
            calendar.timeZone = pkt
        }
        let comps = calendar.dateComponents([.hour, .minute, .second], from: now)
        let h = Float(comps.hour ?? 12)
        let m = Float(comps.minute ?? 0)
        let s = Float(comps.second ?? 0)
        return h + m / 60.0 + s / 3600.0
    }

    private func classifyPhase(_ h: Float) -> TimePhase {
        if h >= 5.0 && h < 11.0 { return .morning }
        if h >= 11.0 && h < 16.0 { return .noon }
        if h >= 16.0 && h < 19.0 { return .evening }
        return .night
    }

    private func celestialDirection(_ h: Float) -> SIMD3<Float> {
        if h >= 5.0 && h <= 19.0 {
            let dayT = (h - 5.0) / 14.0
            let elev = sin(dayT * .pi) * 0.82 + 0.08
            let azim = -0.85 + 1.70 * dayT
            return simd_normalize(SIMD3(azim, elev, -0.82))
        }
        let nightH = h >= 19.0 ? (h - 19.0) : (h + 5.0)
        let nightT = nightH / 10.0
        let elev = sin(nightT * .pi) * 0.62 + 0.16
        let azim = 0.65 - 1.30 * nightT
        return simd_normalize(SIMD3(azim, elev, -0.88))
    }

    private func sample(hours rawH: Float, blend: Float) {
        var h = rawH
        while h < 0 { h += 24 }
        while h >= 24 { h -= 24 }

        var idx = 0
        for i in 0..<(Self.keyframes.count - 1) {
            if h >= Self.keyframes[i].hour && h <= Self.keyframes[i + 1].hour {
                idx = i
                break
            }
        }

        let a = Self.keyframes[idx]
        let b = Self.keyframes[idx + 1]
        let span = max(b.hour - a.hour, 0.0001)
        let rawT = min(max((h - a.hour) / span, 0.0), 1.0)
        let t = rawT * rawT * (3.0 - 2.0 * rawT)

        state.localHours = h
        state.hour = Int(floor(h)) % 24
        state.minute = Int(floor((h - floor(h)) * 60.0)) % 60
        state.phase = classifyPhase(h)

        state.skyZenith = simd_mix(state.skyZenith, simd_mix(a.skyZenith, b.skyZenith, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.skyMid = simd_mix(state.skyMid, simd_mix(a.skyMid, b.skyMid, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.skyHorizon = simd_mix(state.skyHorizon, simd_mix(a.skyHorizon, b.skyHorizon, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.sunColor = simd_mix(state.sunColor, simd_mix(a.sunColor, b.sunColor, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.ambientColor = simd_mix(state.ambientColor, simd_mix(a.ambient, b.ambient, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.fogColor = simd_mix(state.fogColor, simd_mix(a.fog, b.fog, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.cloudLitColor = simd_mix(state.cloudLitColor, simd_mix(a.cloudLit, b.cloudLit, SIMD3(repeating: t)), SIMD3(repeating: blend))
        state.sunDir = simd_normalize(simd_mix(state.sunDir, celestialDirection(h), SIMD3(repeating: blend)))

        state.fogStart += ((a.fogStart + (b.fogStart - a.fogStart) * t) - state.fogStart) * blend
        state.fogEnd += ((a.fogEnd + (b.fogEnd - a.fogEnd) * t) - state.fogEnd) * blend
        state.sunIntensity += ((a.sunIntensity + (b.sunIntensity - a.sunIntensity) * t) - state.sunIntensity) * blend
        state.starAlpha += ((a.starAlpha + (b.starAlpha - a.starAlpha) * t) - state.starAlpha) * blend
        state.navLightIntensity += ((a.navLight + (b.navLight - a.navLight) * t) - state.navLightIntensity) * blend
    }

    func makeSkyGradientImage(size: CGSize = CGSize(width: 64, height: 256)) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let colors = [
                UIColor(red: CGFloat(state.skyZenith.x), green: CGFloat(state.skyZenith.y), blue: CGFloat(state.skyZenith.z), alpha: 1.0).cgColor,
                UIColor(red: CGFloat(state.skyMid.x), green: CGFloat(state.skyMid.y), blue: CGFloat(state.skyMid.z), alpha: 1.0).cgColor,
                UIColor(red: CGFloat(state.skyHorizon.x), green: CGFloat(state.skyHorizon.y), blue: CGFloat(state.skyHorizon.z), alpha: 1.0).cgColor,
                UIColor(red: CGFloat(state.fogColor.x), green: CGFloat(state.fogColor.y), blue: CGFloat(state.fogColor.z), alpha: 1.0).cgColor
            ] as CFArray
            let locations: [CGFloat] = [0.0, 0.38, 0.68, 1.0]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
                ctx.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: 0, y: size.height),
                    options: []
                )
            }
        }
    }
}
