
import Foundation
import Combine
import CoreHaptics
import UIKit

struct HapticMode: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let symbol: String
    let category: String
}

enum HapticLibrary {
    static let modes: [HapticMode] = [
        .init(id: "tap", name: "Tap", detail: "A single crisp impact", symbol: "circle", category: "BASICS"),
        .init(id: "double", name: "Double tap", detail: "Two evenly spaced impacts", symbol: "circle.lefthalf.filled", category: "BASICS"),
        .init(id: "triple", name: "Triple tap", detail: "Three quick impacts", symbol: "ellipsis", category: "BASICS"),
        .init(id: "soft", name: "Soft touch", detail: "Light, rounded feedback", symbol: "hand.tap", category: "BASICS"),
        .init(id: "firm", name: "Firm press", detail: "A strong, defined impact", symbol: "square.fill", category: "BASICS"),

        .init(id: "heartbeat", name: "Heartbeat", detail: "A repeating two-part beat", symbol: "heart", category: "RHYTHM"),
        .init(id: "pulse", name: "Slow pulse", detail: "A gradual rise and release", symbol: "waveform", category: "RHYTHM"),
        .init(id: "rapid", name: "Rapid fire", detail: "A tight sequence of pulses", symbol: "bolt", category: "RHYTHM"),
        .init(id: "stutter", name: "Stutter", detail: "Uneven, interrupted bursts", symbol: "waveform.path", category: "RHYTHM"),
        .init(id: "escalate", name: "Escalation", detail: "Pulses build in strength", symbol: "arrow.up.right", category: "RHYTHM"),

        .init(id: "buzz", name: "Buzz", detail: "A sustained vibration", symbol: "line.3.horizontal", category: "TEXTURES"),
        .init(id: "rough", name: "Rough", detail: "A coarse series of impacts", symbol: "scribble", category: "TEXTURES"),
        .init(id: "flutter", name: "Flutter", detail: "Fine, fast oscillations", symbol: "wind", category: "TEXTURES"),
        .init(id: "thump", name: "Deep thump", detail: "A heavy low-intensity hit", symbol: "circle.inset.filled", category: "TEXTURES"),

        .init(id: "alert", name: "Alert", detail: "Three clear warning bursts", symbol: "bell", category: "SIGNALS"),
        .init(id: "sos", name: "SOS", detail: "Morse-style short and long", symbol: "asterisk", category: "SIGNALS"),
        .init(id: "ramp", name: "Power ramp", detail: "A smooth intensity climb", symbol: "chart.line.uptrend.xyaxis", category: "SIGNALS"),
        .init(id: "knock", name: "Knock", detail: "A natural three-part knock", symbol: "door.left.hand.closed", category: "SIGNALS"),

        .init(id: "random", name: "Random", detail: "Unpredictable bursts with short pauses", symbol: "shuffle", category: "RANDOM")
    ]
}

@MainActor
final class HapticEngine: ObservableObject {

    @Published private(set) var isPlaying = false
    @Published private(set) var status = "READY"

    private var engine: CHHapticEngine?
    private var player: CHHapticPatternPlayer?
    private var stopTask: Task<Void, Never>?

    init() {
        prepare()
    }

    func prepare() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            status = "HAPTICS UNAVAILABLE"
            return
        }

        do {
            let h = try CHHapticEngine()
            h.isAutoShutdownEnabled = true

            h.resetHandler = { [weak self] in
                Task { @MainActor in
                    self?.prepare()
                }
            }

            h.stoppedHandler = { [weak self] reason in
                Task { @MainActor in
                    if reason != .applicationSuspended {
                        self?.isPlaying = false
                    }
                }
            }

            try h.start()

            engine = h
            status = "ENGINE READY"

        } catch {
            status = "ENGINE ERROR"
        }
    }

    func play(
        _ mode: HapticMode,
        intensity: Double,
        sharpness: Double,
        repeatCount: Int,
        repeatForever: Bool = false
    ) {
        stop()

        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            status = "DEVICE DOES NOT SUPPORT HAPTICS"
            return
        }

        do {
            if engine == nil {
                prepare()
            }

            guard let engine else { return }

            try engine.start()

            let events = mode.id == "random"
                ? makeRandomEvents()
                : makeEvents(
                    mode: mode.id,
                    intensity: Float(intensity),
                    sharpness: Float(sharpness)
                )

            let pattern = try CHHapticPattern(
                events: events,
                parameters: []
            )

            let newPlayer = try engine.makePlayer(with: pattern)

            player = newPlayer

            try newPlayer.start(atTime: CHHapticTimeImmediate)

            isPlaying = true

            status = mode.id == "random"
                ? "PLAYING · RANDOM"
                : "PLAYING · \(mode.name.uppercased())"

            let onePass = max(
                0.5,
                events.map {
                    $0.relativeTime + max(0.12, $0.duration)
                }.max() ?? 0.5
            )

            let totalPasses = max(1, repeatCount)

            stopTask = Task { [weak self] in

                var completed = 1

                while repeatForever || completed < totalPasses {

                    try? await Task.sleep(
                        for: .seconds(onePass)
                    )

                    guard !Task.isCancelled else {
                        return
                    }

                    guard let self else {
                        return
                    }

                    do {

                        if mode.id == "random" {

                            let nextPattern = try CHHapticPattern(
                                events: self.makeRandomEvents(),
                                parameters: []
                            )

                            guard let nextPlayer = try self.engine?.makePlayer(
                                with: nextPattern
                            ) else {
                                return
                            }

                            self.player = nextPlayer

                            try nextPlayer.start(
                                atTime: CHHapticTimeImmediate
                            )

                        } else {

                            guard let activePlayer = self.player else {
                                return
                            }

                            try activePlayer.start(
                                atTime: CHHapticTimeImmediate
                            )
                        }

                    } catch {
                        self.isPlaying = false
                        self.status = "PLAYBACK ERROR"
                        return
                    }

                    completed += 1
                }

                if !repeatForever {

                    try? await Task.sleep(
                        for: .seconds(onePass)
                    )

                    guard !Task.isCancelled else {
                        return
                    }

                    self?.isPlaying = false
                    self?.status = "READY"
                    self?.player = nil
                }
            }

        } catch {
            status = "PLAYBACK ERROR"
            isPlaying = false
        }
    }

    // MARK: - Random Pattern Generator

    private func makeRandomEvents() -> [CHHapticEvent] {

        var events: [CHHapticEvent] = []
        var time = 0.0

        // Six seconds of randomized vibration.
        // Active periods are longer than the pauses.

        while time < 6.0 {

            let duration = Double.random(in: 0.14...0.52)

            let params = [
                CHHapticEventParameter(
                    parameterID: .hapticIntensity,
                    value: 1.0
                ),

                CHHapticEventParameter(
                    parameterID: .hapticSharpness,
                    value: Float.random(in: 0.78...1.0)
                )
            ]

            events.append(
                CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: params,
                    relativeTime: time,
                    duration: duration
                )
            )

            // Short randomized silence.
            time += duration + Double.random(in: 0.04...0.15)
        }

        return events
    }

    // MARK: - Stop

    func stop() {

        stopTask?.cancel()
        stopTask = nil

        try? player?.stop(
            atTime: CHHapticTimeImmediate
        )

        player = nil
        isPlaying = false

        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            status = "READY"
        }
    }

    // MARK: - Standard Patterns

    private func makeEvents(
        mode: String,
        intensity: Float,
        sharpness: Float
    ) -> [CHHapticEvent] {

        func hit(
            _ time: Double,
            _ level: Float? = nil,
            _ edge: Float? = nil
        ) -> CHHapticEvent {

            let params = [
                CHHapticEventParameter(
                    parameterID: .hapticIntensity,
                    value: level ?? intensity
                ),

                CHHapticEventParameter(
                    parameterID: .hapticSharpness,
                    value: edge ?? sharpness
                )
            ]

            return CHHapticEvent(
                eventType: .hapticTransient,
                parameters: params,
                relativeTime: time
            )
        }

        func sustained(
            _ time: Double,
            _ duration: Double,
            _ level: Float? = nil
        ) -> CHHapticEvent {

            let params = [
                CHHapticEventParameter(
                    parameterID: .hapticIntensity,
                    value: level ?? intensity
                ),

                CHHapticEventParameter(
                    parameterID: .hapticSharpness,
                    value: sharpness
                )
            ]

            return CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: params,
                relativeTime: time,
                duration: duration
            )
        }

        switch mode {

        case "tap":
            return [hit(0)]

        case "double":
            return [hit(0), hit(0.22)]

        case "triple":
            return [
                hit(0),
                hit(0.16),
                hit(0.32)
            ]

        case "soft":
            return [
                hit(0, min(0.35, intensity * 0.48), 0.18)
            ]

        case "firm":
            return [
                hit(0, max(0.85, intensity), 0.92)
            ]

        case "heartbeat":
            return [
                hit(0, nil, 0.3),
                hit(0.16, nil, 0.55),
                hit(0.68, nil, 0.3),
                hit(0.84, nil, 0.55)
            ]

        case "pulse":
            return [
                sustained(0, 0.9, intensity * 0.7)
            ]

        case "rapid":
            return (0..<9).map {
                hit(Double($0) * 0.085, nil, 0.75)
            }

        case "stutter":
            return [
                hit(0),
                hit(0.08),
                hit(0.3),
                hit(0.38),
                hit(0.46),
                hit(0.85)
            ]

        case "escalate":
            return (0..<5).map {
                hit(
                    Double($0) * 0.2,
                    0.2 + Float($0) * 0.16,
                    0.6
                )
            }

        case "buzz":
            return [
                sustained(0, 1.25, intensity)
            ]

        case "rough":
            return (0..<7).map {
                hit(Double($0) * 0.12, nil, 1)
            }

        case "flutter":
            return (0..<13).map {
                hit(Double($0) * 0.055, nil, 0.95)
            }

        case "thump":
            return [
                hit(0, intensity * 0.82, 0.08)
            ]

        case "alert":
            return [
                hit(0, nil, 0.85),
                hit(0.35, nil, 0.85),
                hit(0.7, nil, 0.85)
            ]

        case "sos":
            return [
                hit(0),
                hit(0.14),
                hit(0.28),
                hit(0.7),
                hit(1.05),
                hit(1.4),
                hit(1.82),
                hit(1.96),
                hit(2.1)
            ]

        case "ramp":
            return (0..<6).map {
                sustained(
                    Double($0) * 0.16,
                    0.24,
                    0.18 + Float($0) * 0.14
                )
            }

        case "knock":
            return [
                hit(0, nil, 0.25),
                hit(0.18, nil, 0.25),
                hit(0.48, nil, 0.25)
            ]

        default:
            return [hit(0)]
        }
    }
}
