# Changelog

All notable changes to **HELIODRIFT for iOS** are documented in this file.

## [1.0.0] - 2027-01-01

### Added
- **Native iOS 3D Flight Engine (`Sources/Engine/FlightSceneController.swift`):** 60 FPS SceneKit + Metal 3D flight simulation built specifically for iPhone and iPad (iOS 16+) with zero third-party dependencies.
- **Playable Procedural 3D JF-17 Thunder (`Sources/Systems/AircraftBuilder.swift`):** Detailed PAF gunmetal-grey airframe with radome nose, pitot probe, bubble canopy, DSI side intakes, cropped-delta wings, centerline drop tank, twin ventral strakes, twin underwing anti-missile pods, PAF tail crest, pulsing boost plume, and dusk/night navigation strobes.
- **Streaming 3D Himalayan Terrain (`Sources/Systems/TerrainGenerator.swift`):** 4-octave ridged multifractal FBM mountain ranges, domain-warped alpine peaks, glacial basins, granite strata coloring, and a winding valley river with seamless chunk recycling.
- **Real-Time Local Time-of-Day System (`Sources/Systems/TimeOfDaySystem.swift`):** Automatically syncs sky gradients, sun/moon lighting, atmospheric fog, cloud illumination, 3D night starfield, and navigation lights to the device's live local clock (`Asia/Karachi` / UTC+05:00 aware) across Morning, Noon, Evening, and Night.
- **Dynamic 3D Volumetric Clouds (`Sources/Systems/CloudSystem.swift`):** Three altitude layers of procedural billowy cloud clusters with fly-through atmospheric mist immersion.
- **Relentless IR Heat-Seeking SAMs, Flares & Anti-Missile Interceptors:** Ridge-launched heat-seeking SAM rockets lock onto the JF-17's engine burner heat until decoyed by burning magnesium flares (`FLARE`) or destroyed mid-air by underwing active-defense interceptors (`INTERCEPT`).
- **Real Terrain Collision (CFIT) & GPWS Warnings:** True canyon terrain clearance checks with `TERRAIN • PULL UP` HUD alerts and cockpit GPWS warning tones.
- **44.1 kHz Real-Time AVAudioEngine Synthesizer (`Sources/Systems/AudioEngine.swift`):** Procedural RD-93 style turbofan exhaust, N2 compressor turbine whine, deep boost reheat roar, canopy slipstream wind, pulsed RWR heat-seeker lock tones, GPWS terrain beeps, flare pop, interceptor launch whoosh, and explosion booms.
- **Native SwiftUI Cockpit HUD & Controls (`Sources/UI/FlightHUDView.swift`):** Touch-drag steering, optional CoreMotion gyroscope tilt steering (`TILT ON/OFF`), tactile `INTERCEPT`, `FLARE`, `BOOST`, and `BRAKE` buttons with haptic feedback, live `KM/H` airspeed, altitude, and zero score counter.
- **XcodeGen & macOS CI Pipeline (`project.yml`, `.github/workflows/ios-build.yml`):** Ready-to-generate Xcode project and automated iOS Simulator build verification on GitHub Actions.
