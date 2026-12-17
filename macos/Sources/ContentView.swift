import SwiftUI

struct ContentView: View {
    @ObservedObject var vm: FocusViewModel

    var body: some View {
        ZStack {
            if vm.isFlipClockActive {
                FlipClockView(vm: vm)
                    .transition(.opacity)
            } else {
                PeacefulBackgroundView(
                    theme: vm.state.selectedTheme,
                    customImagePath: vm.state.customBackgroundPath,
                    dimOpacity: vm.state.backgroundDimOpacity
                )

                VStack(spacing: 16) {
                    // Top Header Bar
                    HeaderBarView(vm: vm)

                    // Main Two-Column Workspace
                    HStack(alignment: .top, spacing: 16) {
                        // Left: Daily Reset Student Routine & Goal Tracker
                        RoutineTrackerCard(vm: vm)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Right: Pomodoro / Normal Timer + Aesthetic Ambience Controls
                        VStack(spacing: 16) {
                            TimerCardView(vm: vm)
                            AmbienceStudioCard(vm: vm)
                        }
                        .frame(width: 390)
                    }
                }
                .padding(20)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: vm.isFlipClockActive)
        .frame(minWidth: 960, minHeight: 650)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Top Header

struct GlassCardModifier: ViewModifier {
    let style: UIStyle
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let borderGradient = LinearGradient(
            colors: [
                Color.white.opacity(style == .liquidGlass ? 0.36 : 0.18),
                Color.white.opacity(0.06)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        content
            .background {
                switch style {
                case .liquidGlass:
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius)
                                .fill(Color.white.opacity(0.04))
                        )
                case .softAurora:
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: cornerRadius)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.cyan.opacity(0.10), Color.purple.opacity(0.10)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                case .minimalDark:
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(Color.black.opacity(0.45))
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(borderGradient, lineWidth: 1)
            )
            .shadow(color: .black.opacity(style == .liquidGlass ? 0.28 : 0.18), radius: 14, x: 0, y: 6)
    }
}

struct GlassIconBadge: View {
    let systemName: String
    let tint: Color
    let useGlass: Bool
    var size: CGFloat = 28

    var body: some View {
        ZStack {
            if useGlass {
                RoundedRectangle(cornerRadius: size * 0.32)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.38), tint.opacity(0.14)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.32)
                            .stroke(
                                LinearGradient(
                                    colors: [.white.opacity(0.55), .white.opacity(0.10)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: tint.opacity(0.25), radius: 6, x: 0, y: 2)
            }
            Image(systemName: systemName)
                .font(.system(size: size * 0.48, weight: .semibold))
                .foregroundColor(useGlass ? .white : tint)
        }
        .frame(width: size, height: size)
    }
}

struct HeaderBarView: View {
    @ObservedObject var vm: FocusViewModel

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                GlassIconBadge(systemName: "checkmark.circle.fill", tint: .cyan, useGlass: vm.state.useGlassIcons, size: 32)
                Text("FocusDay")
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
            }

            Spacer()

            HStack(spacing: 10) {
                StatBadge(icon: "calendar", text: "Day \(vm.state.dayNumber)", color: .indigo, useGlass: vm.state.useGlassIcons)
                StatBadge(icon: "flame.fill", text: "\(vm.state.streakCount)d streak", color: .orange, useGlass: vm.state.useGlassIcons)
                StatBadge(icon: "clock.fill", text: "\(vm.state.todayStudyMinutes)m today", color: .cyan, useGlass: vm.state.useGlassIcons)
                StatBadge(icon: "checkmark.circle.fill", text: "\(vm.completedTasksCount)/\(vm.state.tasks.count) done", color: .green, useGlass: vm.state.useGlassIcons)
            }

            Button {
                vm.enterFlipClock(fullscreen: true)
            } label: {
                Label("Flip Clock", systemImage: "clock.badge.checkmark")
            }
            .buttonStyle(.borderedProminent)
            .tint(.indigo)
            .help("Enter fullscreen aesthetic Flip Clock screensaver")

            Menu {
                Button {
                    vm.startNewDayManually()
                } label: {
                    Label("Advance to Day \(vm.state.dayNumber + 1)", systemImage: "sunrise.fill")
                }

                Button {
                    vm.stepBackOneDay()
                } label: {
                    Label("Step Back to Day \(max(1, vm.state.dayNumber - 1))", systemImage: "arrow.uturn.backward")
                }
                .disabled(vm.state.dayNumber <= 1)

                Divider()

                Button {
                    vm.resetToDayOne(clearHistory: false)
                } label: {
                    Label("Reset to Day 1 (Keep History)", systemImage: "1.circle")
                }

                Button(role: .destructive) {
                    vm.resetToDayOne(clearHistory: true)
                } label: {
                    Label("Full Reset to Day 1 (Clear All)", systemImage: "trash")
                }
            } label: {
                Label("Day \(vm.state.dayNumber)", systemImage: "calendar.badge.clock")
            }
            .menuStyle(.borderedButton)
            .fixedSize()
            .help("Advance day, step back, or reset back to Day 1")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .modifier(GlassCardModifier(style: vm.state.uiStyle, cornerRadius: 14))
    }
}

struct StatBadge: View {
    let icon: String
    let text: String
    let color: Color
    var useGlass: Bool = true

    var body: some View {
        HStack(spacing: 6) {
            GlassIconBadge(systemName: icon, tint: color, useGlass: useGlass, size: 22)
            Text(text)
                .font(.caption.weight(.semibold))
                .foregroundColor(.white)
        }
        .padding(.leading, 4)
        .padding(.trailing, 10)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.28), in: Capsule())
        .overlay(
            Capsule().stroke(Color.white.opacity(useGlass ? 0.18 : 0.06), lineWidth: 1)
        )
    }
}

// MARK: - Left Card: Daily Routine & Goal Tracker

struct RoutineTrackerCard: View {
    @ObservedObject var vm: FocusViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Progress header
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Today's Routine")
                        .font(.headline)
                    Spacer()
                    Text("\(Int((vm.completionProgress * 100).rounded()))%")
                        .font(.callout.weight(.bold).monospacedDigit())
                        .foregroundColor(.green)
                }

                ProgressView(value: vm.completionProgress)
                    .tint(.green)
            }

            Divider()

            // Categorized Task List
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(vm.groupedCategories, id: \.self) { category in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(category)
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.top, 2)

                            ForEach(vm.state.tasks.filter { $0.category == category }) { task in
                                TaskRowView(
                                    task: task,
                                    isActiveTimer: vm.activeTaskTitle == task.title && vm.isTimerRunning,
                                    onToggle: { vm.toggleTask(task.id) },
                                    onStartTimer: { vm.startTimerForTask(task) },
                                    onDelete: { vm.deleteTask(task.id) }
                                )
                            }
                        }
                    }
                }
                .padding(.trailing, 4)
            }

            Divider()

            // Add New Task Bar
            HStack(spacing: 8) {
                TextField("Time", text: $vm.newTaskTime)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 72)

                TextField("Add daily habit or study task...", text: $vm.newTaskTitle, onCommit: {
                    vm.addTask()
                })
                .textFieldStyle(.roundedBorder)

                TextField("Category", text: $vm.newTaskCategory)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 120)

                TextField("Min", text: $vm.newTaskMinutesText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 44)

                Button {
                    vm.addTask()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.borderless)
                .disabled(vm.newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            // Quick Notes
            HStack(spacing: 8) {
                GlassIconBadge(systemName: "note.text", tint: .yellow, useGlass: vm.state.useGlassIcons, size: 24)
                TextField("Quick notes or today's focus target...", text: Binding(
                    get: { vm.state.dailyNotes },
                    set: {
                        vm.state.dailyNotes = $0
                        vm.save()
                    }
                ))
                .textFieldStyle(.roundedBorder)
            }

            // Recent History Strip
            if !vm.state.history.isEmpty {
                HStack(spacing: 8) {
                    Text("Recent Days:")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.white.opacity(0.7))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(vm.state.history.suffix(7)) { rec in
                                Text("D\(rec.dayNumber): \(rec.completedCount)/\(rec.totalCount) (\(rec.studyMinutes)m)")
                                    .font(.caption2.monospacedDigit())
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Color.white.opacity(0.10), in: Capsule())
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .modifier(GlassCardModifier(style: vm.state.uiStyle, cornerRadius: 16))
    }
}

struct TaskRowView: View {
    let task: RoutineTask
    let isActiveTimer: Bool
    let onToggle: () -> Void
    let onStartTimer: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: task.isCompleted ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundColor(task.isCompleted ? .green : .white.opacity(0.75))
            }
            .buttonStyle(.plain)

            if let time = task.scheduledTime {
                Text(time)
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundColor(.cyan)
                    .frame(width: 64, alignment: .leading)
            }

            Text(task.title)
                .font(.body)
                .strikethrough(task.isCompleted, color: .white.opacity(0.5))
                .foregroundColor(task.isCompleted ? .white.opacity(0.5) : .white)
                .lineLimit(2)

            Spacer()

            if let mins = task.durationMinutes {
                Button(action: onStartTimer) {
                    HStack(spacing: 4) {
                        Image(systemName: isActiveTimer ? "waveform" : "play.fill")
                            .font(.caption2)
                        Text("\(mins)m")
                            .font(.caption.weight(.semibold).monospacedDigit())
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isActiveTimer ? Color.cyan.opacity(0.35) : Color.white.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)
                .help("Start \(mins)-minute timer for this task")
            }

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.45))
            }
            .buttonStyle(.plain)
            .help("Remove task")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Right Top Card: Pomodoro & Normal Timer

struct TimerCardView: View {
    @ObservedObject var vm: FocusViewModel

    var body: some View {
        VStack(spacing: 12) {
            Picker("Timer Mode", selection: Binding(
                get: { vm.timerMode },
                set: { vm.switchMode($0) }
            )) {
                ForEach(TimerMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if vm.timerMode == .pomodoro {
                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        PhasePill(title: "Focus", active: vm.pomodoroPhase == .focus) {
                            vm.pomodoroPhase = .focus
                            vm.resetTimerForCurrentMode()
                        }
                        PhasePill(title: "Short Break", active: vm.pomodoroPhase == .shortBreak) {
                            vm.pomodoroPhase = .shortBreak
                            vm.resetTimerForCurrentMode()
                        }
                        PhasePill(title: "Long Break", active: vm.pomodoroPhase == .longBreak) {
                            vm.pomodoroPhase = .longBreak
                            vm.resetTimerForCurrentMode()
                        }
                    }

                    HStack(spacing: 6) {
                        Text("Preset:")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.6))
                        Button("25/5") { vm.setPomodoroPreset(focus: 25, shortBreak: 5, longBreak: 15) }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .tint(vm.state.focusMinutesSetting == 25 ? .cyan : .white.opacity(0.5))
                        Button("50/10") { vm.setPomodoroPreset(focus: 50, shortBreak: 10, longBreak: 20) }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .tint(vm.state.focusMinutesSetting == 50 ? .cyan : .white.opacity(0.5))
                        Button("90/15") { vm.setPomodoroPreset(focus: 90, shortBreak: 15, longBreak: 30) }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .tint(vm.state.focusMinutesSetting == 90 ? .cyan : .white.opacity(0.5))
                    }
                }
            } else if vm.timerMode == .countdown {
                HStack(spacing: 6) {
                    ForEach([10, 20, 25, 30, 45, 60], id: \.self) { mins in
                        Button("\(mins)m") {
                            vm.setCountdownPreset(minutes: mins)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(vm.countdownMinutes == mins ? .cyan : .white.opacity(0.6))
                    }
                }
            }

            // Circular Timer Ring
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.14), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: min(1, max(0, vm.timerProgress)))
                    .stroke(
                        vm.timerMode == .pomodoro && vm.pomodoroPhase != .focus ? Color.green : Color.cyan,
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: vm.timerProgress)

                VStack(spacing: 4) {
                    Text(vm.formattedTimerString)
                        .font(.system(size: 38, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundColor(.white)

                    if let activeTitle = vm.activeTaskTitle {
                        Text(activeTitle)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.75))
                            .lineLimit(1)
                            .frame(maxWidth: 130)
                    } else if vm.timerMode == .pomodoro {
                        Text("\(vm.state.pomodorosCompletedToday) pomodoros today")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.7))
                    }
                }
            }
            .frame(width: 165, height: 165)
            .padding(.vertical, 4)

            // Controls
            HStack(spacing: 12) {
                Button {
                    vm.resetTimerForCurrentMode()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)

                Button {
                    vm.isTimerRunning.toggle()
                } label: {
                    Label(vm.isTimerRunning ? "Pause" : "Start", systemImage: vm.isTimerRunning ? "pause.fill" : "play.fill")
                        .frame(minWidth: 90)
                }
                .buttonStyle(.borderedProminent)
                .tint(vm.isTimerRunning ? .orange : .cyan)

                if vm.timerMode == .pomodoro {
                    Button {
                        vm.skipPomodoroPhase()
                    } label: {
                        Image(systemName: "forward.end.fill")
                    }
                    .buttonStyle(.bordered)
                    .help("Skip to next phase")
                }
            }
        }
        .padding(16)
        .modifier(GlassCardModifier(style: vm.state.uiStyle, cornerRadius: 16))
    }
}

struct PhasePill: View {
    let title: String
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(active ? Color.cyan.opacity(0.35) : Color.white.opacity(0.10), in: Capsule())
            .buttonStyle(.plain)
    }
}

// MARK: - Right Bottom Card: Peaceful Background & Ambient Music

struct AmbienceStudioCard: View {
    @ObservedObject var vm: FocusViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                GlassIconBadge(systemName: "sparkles", tint: .cyan, useGlass: vm.state.useGlassIcons, size: 24)
                Text("Peaceful Ambience & UI")
                    .font(.headline)
                Spacer()
                Toggle("Glass Icons", isOn: Binding(
                    get: { vm.state.useGlassIcons },
                    set: { vm.state.useGlassIcons = $0; vm.save() }
                ))
                .toggleStyle(.checkbox)
                .font(.caption)
            }

            // UI Glass Style
            Picker("UI Style", selection: Binding(
                get: { vm.state.uiStyle },
                set: { vm.state.uiStyle = $0; vm.save() }
            )) {
                ForEach(UIStyle.allCases) { style in
                    Text(style.rawValue).tag(style)
                }
            }
            .pickerStyle(.segmented)

            // Background Theme Picker
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Background")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white.opacity(0.75))
                    Spacer()
                    Button("Choose Image...") {
                        vm.chooseCustomBackground()
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 6)], spacing: 6) {
                    ForEach(BackgroundTheme.allCases) { theme in
                        Button {
                            vm.selectTheme(theme)
                        } label: {
                            Text(theme.rawValue)
                                .font(.caption2.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(
                                    vm.state.selectedTheme == theme ? Color.cyan.opacity(0.35) : Color.white.opacity(0.10),
                                    in: RoundedRectangle(cornerRadius: 7)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    Text("Dim")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.7))
                    Slider(value: Binding(
                        get: { vm.state.backgroundDimOpacity },
                        set: {
                            vm.state.backgroundDimOpacity = $0
                            vm.save()
                        }
                    ), in: 0.0...0.75)
                }
            }

            Divider()

            // Ambient Music Picker
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Focus Music / Sound")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.white.opacity(0.75))
                    Spacer()
                    Button("Load Audio...") {
                        vm.chooseCustomAudio()
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 6)], spacing: 6) {
                    ForEach(AmbientSound.allCases) { sound in
                        Button {
                            vm.selectSound(sound)
                        } label: {
                            Text(sound.rawValue)
                                .font(.caption2.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(
                                    vm.state.selectedSound == sound ? Color.green.opacity(0.35) : Color.white.opacity(0.10),
                                    in: RoundedRectangle(cornerRadius: 7)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.7))
                    Slider(value: Binding(
                        get: { Double(vm.state.soundVolume) },
                        set: { vm.updateVolume(Float($0)) }
                    ), in: 0.0...1.0)
                }
            }
        }
        .padding(16)
        .modifier(GlassCardModifier(style: vm.state.uiStyle, cornerRadius: 16))
    }
}
