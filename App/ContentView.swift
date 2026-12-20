
import SwiftUI

struct ContentView: View {
    @StateObject private var haptics = HapticEngine()

    @State private var selectedID = "tap"
    @State private var intensity = 0.75
    @State private var sharpness = 0.55
    @State private var repeats = 1
    @State private var repeatForever = false

    private let grouped = [
        "BASICS",
        "RHYTHM",
        "TEXTURES",
        "SIGNALS",
        "RANDOM"
    ]

    private var selected: HapticMode {
        HapticLibrary.modes.first(where: {
            $0.id == selectedID
        }) ?? HapticLibrary.modes[0]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 27) {
                    header
                    featured
                    controls
                    modeList
                    footer
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 34)
            }
        }
        .preferredColorScheme(.dark)
        .onDisappear {
            haptics.stop()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("HAPTIC LAB")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(2.4)
                    .foregroundStyle(.white.opacity(0.48))

                Text("Feel the\ndifference.")
                    .font(.system(size: 38, weight: .semibold, design: .rounded))
                    .tracking(-1.8)
                    .lineSpacing(-4)
                    .foregroundStyle(.white)
            }

            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(Color.white.opacity(0.085))
                    .overlay {
                        RoundedRectangle(cornerRadius: 23, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    }

                Image(systemName: "waveform")
                    .font(.system(size: 25, weight: .medium))
                    .foregroundStyle(.white.opacity(0.88))
            }
            .frame(width: 66, height: 66)
        }
    }

    // MARK: - Selected Pattern

    private var featured: some View {
        VStack(alignment: .leading, spacing: 17) {
            HStack {
                Label(
                    "SELECTED PATTERN",
                    systemImage: "dot.radiowaves.left.and.right"
                )
                .font(.system(size: 10, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.45))

                Spacer()

                Text(haptics.status)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundStyle(
                        haptics.isPlaying
                            ? .white
                            : .white.opacity(0.35)
                    )
            }

            HStack(spacing: 15) {
                ZStack {
                    RoundedRectangle(cornerRadius: 17, style: .continuous)
                        .fill(Color.white)

                    Image(systemName: selected.symbol)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(.black)
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 4) {
                    Text(selected.name)
                        .font(.system(size: 21, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(selected.detail)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.48))
                }

                Spacer(minLength: 0)
            }

            Button {
                if haptics.isPlaying {
                    haptics.stop()
                } else {
                    haptics.play(
                        selected,
                        intensity: intensity,
                        sharpness: sharpness,
                        repeatCount: repeats,
                        repeatForever: repeatForever
                    )
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: haptics.isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .bold))

                    Text(haptics.isPlaying ? "STOP TEST" : "PLAY PATTERN")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(1.35)

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .opacity(0.45)
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 18)
                .frame(height: 53)
                .background(
                    Color.white,
                    in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(
            Color.white.opacity(0.055),
            in: RoundedRectangle(cornerRadius: 25, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .stroke(Color.white.opacity(0.09), lineWidth: 1)
        }
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(spacing: 16) {
            HStack {
                Text("OUTPUT")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(.white.opacity(0.45))

                Spacer()

                Text("CUSTOMIZE")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.3)
                    .foregroundStyle(.white.opacity(0.28))
            }

            parameterRow(
                title: "Intensity",
                value: $intensity
            )

            parameterRow(
                title: "Sharpness",
                value: $sharpness
            )

            // Repeat count

            HStack {
                Text("Repeats")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.75))

                Spacer()

                HStack(spacing: 0) {
                    repeatButton(
                        "−",
                        enabled: repeats > 1 && !repeatForever
                    ) {
                        repeats = max(1, repeats - 1)
                    }

                    Text(repeatForever ? "∞" : "\(repeats)x")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                        .frame(width: 44)

                    repeatButton(
                        "+",
                        enabled: repeats < 5 && !repeatForever
                    ) {
                        repeats = min(5, repeats + 1)
                    }
                }
                .background(
                    Color.white.opacity(0.07),
                    in: Capsule()
                )
            }

            // Repeat forever checkbox

            Button {
                repeatForever.toggle()
            } label: {
                HStack(spacing: 10) {
                    Image(
                        systemName: repeatForever
                            ? "checkmark.square.fill"
                            : "square"
                    )
                    .font(.system(size: 17, weight: .medium))

                    Text("Repeat forever")
                        .font(.system(size: 13, weight: .medium))

                    Spacer()

                    Text(repeatForever ? "ON" : "OFF")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(.white.opacity(0.38))
                }
                .foregroundStyle(
                    .white.opacity(repeatForever ? 1 : 0.72)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 3)
    }

    // MARK: - Sliders

    private func parameterRow(
        title: String,
        value: Binding<Double>
    ) -> some View {
        HStack(spacing: 14) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 72, alignment: .leading)

            Slider(value: value, in: 0.05...1)
                .tint(.white)

            Text("\(Int(value.wrappedValue * 100))")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.42))
                .frame(width: 27, alignment: .trailing)
        }
    }

    // MARK: - Repeat Buttons

    private func repeatButton(
        _ title: String,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(
                    enabled ? .white : .white.opacity(0.2)
                )
                .frame(width: 34, height: 30)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: - Pattern Library

    private var modeList: some View {
        VStack(alignment: .leading, spacing: 19) {
            HStack(alignment: .firstTextBaseline) {
                Text("PATTERN LIBRARY")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(.white.opacity(0.45))

                Spacer()

                Text("\(HapticLibrary.modes.count) MODES")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.3))
            }

            ForEach(grouped, id: \.self) { category in
                VStack(alignment: .leading, spacing: 8) {
                    Text(category)
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(.white.opacity(0.3))
                        .padding(.bottom, 2)

                    ForEach(
                        HapticLibrary.modes.filter {
                            $0.category == category
                        }
                    ) { mode in
                        modeRow(mode)
                    }
                }
            }
        }
    }

    // MARK: - Individual Mode

    private func modeRow(_ mode: HapticMode) -> some View {
        let active = selectedID == mode.id

        return Button {
            haptics.stop()
            selectedID = mode.id
        } label: {
            HStack(spacing: 13) {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: 12,
                        style: .continuous
                    )
                    .fill(
                        active
                            ? Color.white
                            : Color.white.opacity(0.065)
                    )

                    Image(systemName: mode.symbol)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(
                            active
                                ? .black
                                : .white.opacity(0.78)
                        )
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 3) {
                    Text(mode.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(
                            .white.opacity(active ? 1 : 0.83)
                        )

                    Text(mode.detail)
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.35))
                }

                Spacer()

                Image(
                    systemName: active
                        ? "checkmark"
                        : "chevron.right"
                )
                .font(.system(size: active ? 11 : 10, weight: .semibold))
                .foregroundStyle(
                    .white.opacity(active ? 1 : 0.18)
                )
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle()
                .fill(Color.white.opacity(0.1))
                .frame(height: 1)

            HStack {
                Text("HAPTIC LAB  /  01")
                Spacer()
                Text("CORE HAPTICS")
            }
            .font(.system(size: 8, weight: .medium, design: .monospaced))
            .tracking(1)
            .foregroundStyle(.white.opacity(0.24))

            Text(
                "For the best results, test on a physical iPhone. Haptics may behave differently across devices and settings."
            )
            .font(.system(size: 10))
            .foregroundStyle(.white.opacity(0.28))
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }
}
