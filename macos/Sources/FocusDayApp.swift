import SwiftUI

@main
struct FocusDayApp: App {
    @StateObject private var vm = FocusViewModel()

    var body: some Scene {
        Window("FocusDay", id: "main") {
            ContentView(vm: vm)
        }
        .windowStyle(.hiddenTitleBar)

        MenuBarExtra {
            VStack(alignment: .leading, spacing: 6) {
                Text("FocusDay")
                    .font(.headline)
                Text("Tasks: \(vm.completedTasksCount)/\(vm.state.tasks.count) • \(vm.state.todayStudyMinutes)m studied")
                    .font(.caption)
                Divider()
                Button(vm.isTimerRunning ? "Pause Timer (\(vm.formattedTimerString))" : "Start Timer (\(vm.formattedTimerString))") {
                    vm.isTimerRunning.toggle()
                }
                Button(vm.state.selectedSound == .off ? "Play Lo-Fi Pad" : "Mute Ambience") {
                    vm.selectSound(vm.state.selectedSound == .off ? .lofiPad : .off)
                }
                Button(vm.isFlipClockActive ? "Exit Flip Clock" : "Flip Clock Screensaver") {
                    if vm.isFlipClockActive {
                        vm.exitFlipClock()
                    } else {
                        vm.enterFlipClock(fullscreen: true)
                    }
                }
                Divider()
                Button("Quit FocusDay") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding(6)
        } label: {
            Text(vm.isTimerRunning ? "\(vm.formattedTimerString) · \(vm.completedTasksCount)/\(vm.state.tasks.count)" : "Day \(vm.state.dayNumber) · \(vm.completedTasksCount)/\(vm.state.tasks.count)")
                .monospacedDigit()
        }
    }
}
