import SwiftUI

struct FlipClockView: View {
    @ObservedObject var vm: FocusViewModel

    private var timeParts: (hour: String, minute: String, second: String, ampm: String?) {
        let cal = Calendar.current
        let comps = cal.dateComponents([.hour, .minute, .second], from: vm.currentDate)
        let rawHour = comps.hour ?? 0
        let minute = comps.minute ?? 0
        let second = comps.second ?? 0

        if vm.state.flipClock24Hour {
            return (
                String(format: "%02d", rawHour),
                String(format: "%02d", minute),
                String(format: "%02d", second),
                nil
            )
        } else {
            let ampm = rawHour >= 12 ? "PM" : "AM"
            let h12 = rawHour % 12 == 0 ? 12 : rawHour % 12
            return (
                String(format: "%02d", h12),
                String(format: "%02d", minute),
                String(format: "%02d", second),
                ampm
            )
        }
    }

    private var dateSubtitle: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d"
        return f.string(from: vm.currentDate)
    }

    var body: some View {
        ZStack {
            if vm.state.flipClockClassicDark {
                Color(red: 0.04, green: 0.04, blue: 0.05)
                    .ignoresSafeArea()
            } else {
                PeacefulBackgroundView(
                    theme: vm.state.selectedTheme,
                    customImagePath: vm.state.customBackgroundPath,
                    dimOpacity: max(0.35, vm.state.backgroundDimOpacity)
                )
            }

            VStack(spacing: 28) {
                Spacer()

                // Date
                Text(dateSubtitle.uppercased())
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .tracking(3)
                    .foregroundColor(.white.opacity(0.55))

                // Giant Split-Flap Clock Tiles
                HStack(spacing: 18) {
                    FlipCardTile(
                        text: timeParts.hour,
                        badge: timeParts.ampm,
                        classicDark: vm.state.flipClockClassicDark,
                        width: 210,
                        height: 230,
                        fontSize: 132
                    )

                    ColonSeparator()

                    FlipCardTile(
                        text: timeParts.minute,
                        badge: nil,
                        classicDark: vm.state.flipClockClassicDark,
                        width: 210,
                        height: 230,
                        fontSize: 132
                    )

                    if vm.state.flipClockShowSeconds {
                        ColonSeparator()

                        FlipCardTile(
                            text: timeParts.second,
                            badge: nil,
                            classicDark: vm.state.flipClockClassicDark,
                            width: 155,
                            height: 230,
                            fontSize: 96
                        )
                    }
                }
                .padding(.horizontal, 24)

                // Active Timer & Ambience Pill
                HStack(spacing: 16) {
                    HStack(spacing: 8) {
                        Image(systemName: vm.isTimerRunning ? "timer" : "pause.circle")
                            .foregroundColor(vm.isTimerRunning ? .cyan : .white.opacity(0.6))
                        Text(vm.formattedTimerString)
                            .font(.system(size: 16, weight: .semibold, design: .rounded).monospacedDigit())
                            .foregroundColor(.white.opacity(0.9))
                        if let taskTitle = vm.activeTaskTitle {
                            Text("· \(taskTitle)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                                .lineLimit(1)
                                .frame(maxWidth: 200)
                        }
                        Button {
                            vm.isTimerRunning.toggle()
                        } label: {
                            Image(systemName: vm.isTimerRunning ? "pause.fill" : "play.fill")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.08), in: Capsule())

                    if vm.state.selectedSound != .off {
                        HStack(spacing: 6) {
                            Image(systemName: "waveform")
                                .foregroundColor(.green)
                            Text(vm.state.selectedSound.rawValue)
                                .font(.caption.weight(.medium))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.08), in: Capsule())
                    }
                }

                Spacer()

                // Bottom Screensaver Controls
                HStack(spacing: 14) {
                    Toggle("24h", isOn: Binding(
                        get: { vm.state.flipClock24Hour },
                        set: { vm.state.flipClock24Hour = $0; vm.save() }
                    ))
                    .toggleStyle(.checkbox)

                    Toggle("Seconds", isOn: Binding(
                        get: { vm.state.flipClockShowSeconds },
                        set: { vm.state.flipClockShowSeconds = $0; vm.save() }
                    ))
                    .toggleStyle(.checkbox)

                    Toggle("Classic Matte", isOn: Binding(
                        get: { vm.state.flipClockClassicDark },
                        set: { vm.state.flipClockClassicDark = $0; vm.save() }
                    ))
                    .toggleStyle(.checkbox)

                    Picker("Auto-Screensaver", selection: Binding(
                        get: { vm.state.flipClockAutoIdleMinutes },
                        set: { vm.state.flipClockAutoIdleMinutes = $0; vm.save() }
                    )) {
                        Text("Idle: Off").tag(0)
                        Text("Idle: 1m").tag(1)
                        Text("Idle: 3m").tag(3)
                        Text("Idle: 5m").tag(5)
                        Text("Idle: 10m").tag(10)
                    }
                    .frame(width: 130)

                    Spacer()

                    Button {
                        vm.exitFlipClock()
                    } label: {
                        Label("Exit Flip Clock (Esc)", systemImage: "xmark.circle.fill")
                    }
                    .buttonStyle(.bordered)
                    .keyboardShortcut(.escape, modifiers: [])
                }
                .font(.caption)
                .foregroundColor(.white.opacity(0.75))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(24)
        }
        .preferredColorScheme(.dark)
    }
}

struct ColonSeparator: View {
    var body: some View {
        VStack(spacing: 26) {
            Circle()
                .fill(Color.white.opacity(0.35))
                .frame(width: 12, height: 12)
            Circle()
                .fill(Color.white.opacity(0.35))
                .frame(width: 12, height: 12)
        }
    }
}

struct FlipCardTile: View {
    let text: String
    let badge: String?
    let classicDark: Bool
    let width: CGFloat
    let height: CGFloat
    let fontSize: CGFloat

    var body: some View {
        ZStack {
            // Card Background
            RoundedRectangle(cornerRadius: 22)
                .fill(
                    classicDark
                    ? LinearGradient(
                        colors: [Color(red: 0.12, green: 0.12, blue: 0.14), Color(red: 0.08, green: 0.08, blue: 0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    : LinearGradient(
                        colors: [Color.white.opacity(0.16), Color.white.opacity(0.08)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.white.opacity(classicDark ? 0.08 : 0.20), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.55), radius: 20, x: 0, y: 10)

            // Flip Digits
            Text(text)
                .font(.system(size: fontSize, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(Color(red: 0.93, green: 0.93, blue: 0.90))
                .contentTransition(.numericText())
                .animation(.spring(response: 0.35, dampingFraction: 0.8), value: text)

            // Authentic Split-Flap Center Hinge Line
            Rectangle()
                .fill(Color.black.opacity(0.65))
                .frame(height: 3)

            // Side hinge notches
            HStack {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black.opacity(0.75))
                    .frame(width: 6, height: 18)
                Spacer()
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.black.opacity(0.75))
                    .frame(width: 6, height: 18)
            }

            // AM / PM badge
            if let badge {
                VStack {
                    HStack {
                        Text(badge)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.65))
                            .padding(.top, 14)
                            .padding(.leading, 16)
                        Spacer()
                    }
                    Spacer()
                }
            }
        }
        .frame(width: width, height: height)
    }
}
