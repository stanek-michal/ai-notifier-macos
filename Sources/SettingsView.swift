import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings

    var body: some View {
        Form {
            Section("Polling agent") {
                HStack {
                    Text("Command:")
                        .frame(width: 110, alignment: .trailing)
                    TextField("claude", text: $settings.binaryPath)
                        .textFieldStyle(.roundedBorder)
                }
                HStack {
                    Text("Project folder:")
                        .frame(width: 110, alignment: .trailing)
                    TextField("", text: $settings.projectFolder)
                        .textFieldStyle(.roundedBorder)
                    Button("Choose…") { chooseProjectFolder() }
                }
                HStack(alignment: .top) {
                    Text("Prompt:")
                        .frame(width: 110, alignment: .trailing)
                    TextEditor(text: $settings.pollPrompt)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 140)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(.secondary.opacity(0.3), lineWidth: 1))
                }
                HStack {
                    Text("Interval (min):")
                        .frame(width: 110, alignment: .trailing)
                    TextField("", value: Binding(
                        get: { max(1, Int(settings.pollIntervalSeconds / 60)) },
                        set: { settings.pollIntervalSeconds = Double(max(1, $0)) * 60 }
                    ), format: .number)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 80)
                    Spacer()
                }
                HStack {
                    Spacer().frame(width: 110)
                    Toggle("Skip permission prompts (claude → --dangerously-skip-permissions, agent → --yolo)",
                           isOn: $settings.skipPermissions)
                    Spacer()
                }
            }

            Section("Startup") {
                HStack {
                    Spacer().frame(width: 110)
                    Toggle("Launch at login", isOn: Binding(
                        get: { settings.launchAtLogin },
                        set: { newVal in
                            settings.launchAtLogin = newVal
                            LaunchAtLogin.set(newVal)
                        }
                    ))
                    Spacer()
                }
            }

            Section {
                Text("A bare command name (like `claude` or `agent`) is resolved via PATH — no absolute path needed. The agent is invoked as `<command> -p <prompt>`. The same command is used for the periodic poll and the semantic diff; diff output is expected to begin with SAME or DIFFERENT on the first line.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(24)
        .frame(width: 560)
    }

    private func chooseProjectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        if !settings.projectFolder.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: settings.projectFolder, isDirectory: true)
        }
        if panel.runModal() == .OK, let url = panel.url {
            settings.projectFolder = url.path
        }
    }
}
