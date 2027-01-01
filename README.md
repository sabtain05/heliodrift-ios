# HELIODRIFT for iOS

A native iOS 3D open-world **JF-17 Thunder** flight experience across the Himalayas, built exclusively for iPhone and iPad using **Swift**, **SwiftUI**, **SceneKit (Metal)**, **CoreMotion**, and **AVAudioEngine**.

## Features

- **Playable 3D JF-17 Thunder:** Multi-part procedural PAF gunmetal-grey airframe with pointed radome and pitot probe, bubble canopy, DSI intakes, cropped-delta wings, centerline drop tank, twin ventral strakes, twin underwing anti-missile pods, PAF tail crest, dynamic boost plume, and dusk/night aviation navigation lights.
- **Streaming 3D Himalayan Terrain:** Endless procedural mountain ranges generated with 4-octave ridged multifractal FBM, domain warping, snow-covered peaks, glacial basins, and a winding valley river—with zero static background images.
- **Real-Time Local Sky & Lighting:** Automatically matches your iPhone or iPad's local clock (`Asia/Karachi` / UTC+05:00 aware) with smooth transitions across:
  - **Morning (05:00–10:59):** Soft golden sunrise, light-blue sky, and warm valley mist.
  - **Noon (11:00–15:59):** Bright cerulean Himalayan sky, crisp daylight, and high visibility.
  - **Evening (16:00–18:59):** Golden-hour amber/orange horizon and dramatic canyon shadows.
  - **Night (19:00–04:59):** Deep navy sky, moonlight, twinkling 3D starfield, and glowing navigation lights.
- **Dynamic 3D Volumetric Clouds:** Three altitude layers of procedural billowy clouds that naturally surround and partially obscure the aircraft when flying through them.
- **Relentless Heat-Seeking SAMs & Active Defense:** Ridge-launched IR heat-seeking rockets lock onto your JF-17's engine burner heat (tracking even harder during `BOOST`) and never give up until you deploy **Flares** (`FLARE`) or shoot them down mid-air with your **Anti-Missile Interceptors** (`INTERCEPT`).
- **Real Terrain Collision (CFIT) & GPWS:** Authentic mountain/canyon collision detection with live `TERRAIN • PULL UP` cautions and cockpit GPWS warning tones.
- **44.1 kHz Real-Time Synthesized Audio:** Native `AVAudioEngine` real-time synthesizer for RD-93 style turbofan exhaust, N2 compressor whine, boost reheat roar, canopy wind, RWR heat-seeker lock tones, GPWS alerts, flare pops, interceptor launch whoosh, and mid-air detonation booms.
- **iOS-First Controls & Haptics:** Touch-drag steering, toggleable CoreMotion gyroscope tilt steering (`TILT ON/OFF`), tactile `INTERCEPT`, `FLARE`, `BOOST`, and `BRAKE` controls, haptic feedback, and a clean cockpit HUD with `KM/H` airspeed and altitude (no score system).

## Controls (iPhone & iPad)

| Action | iOS Control |
| :--- | :--- |
| Pitch & Bank (Steer) | Drag Anywhere on Screen or Enable `TILT ON` |
| Engine Boost | Hold `BOOST` Button |
| Airbrake | Hold `BRAKE` Button |
| Deploy Countermeasure Flares | Tap `FLARE` Button |
| Fire Anti-Missile Interceptor | Tap `INTERCEPT` Button |
| Pause / Resume | Tap `PAUSE` Button |

## Requirements

- **iOS 16.0+** (iPhone & iPad)
- **Xcode 15.0+** on macOS
- **XcodeGen** (`brew install xcodegen`)

## Build & Run in Xcode

1. Clone the repository:

```bash
git clone https://github.com/sabtain05/heliodrift-ios.git
cd heliodrift-ios
```

2. Generate the Xcode project:

```bash
xcodegen generate
```

3. Open `Heliodrift.xcodeproj` in Xcode, select an iPhone or iPad target (or iOS Simulator), and press **Run (`Cmd + R`)**.

## License

MIT

---

**A Sabtain Ali production**
