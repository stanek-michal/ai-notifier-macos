import Foundation

struct AgentRunResult: Sendable {
    let stdout: String
    let stderr: String
    let exitCode: Int32
    let timedOut: Bool
}

enum AgentRunError: Error {
    case launchFailed(String)
}

enum AgentRunner {
    static func run(binary: String, args: [String], workingDirectory: String?, skipPermissions: Bool, timeout: TimeInterval) async -> Result<AgentRunResult, AgentRunError> {
        await withCheckedContinuation { continuation in
            let proc = Process()
            let fullArgs = args + permissionArgs(for: binary, skip: skipPermissions)
            proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
            proc.arguments = ["-l", "-c", "exec \"$@\"", "ainotifier-exec", binary] + fullArgs
            AppLogger.info("Spawning: /bin/zsh -l -c 'exec \"$@\"' ainotifier-exec \(binary) \(fullArgs.joined(separator: " "))")

            let cwd = workingDirectory?.trimmingCharacters(in: .whitespaces).nonEmpty
                ?? FileManager.default.homeDirectoryForCurrentUser.path
            proc.currentDirectoryURL = URL(fileURLWithPath: cwd, isDirectory: true)

            let outPipe = Pipe()
            let errPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = errPipe
            proc.standardInput = FileHandle.nullDevice

            var env = ProcessInfo.processInfo.environment
            let extraPath = "/opt/homebrew/bin:/usr/local/bin"
            if let existing = env["PATH"] {
                env["PATH"] = existing.contains(extraPath) ? existing : "\(extraPath):\(existing)"
            } else {
                env["PATH"] = "\(extraPath):/usr/bin:/bin"
            }
            proc.environment = env

            let outBuf = DataBuffer()
            let errBuf = DataBuffer()
            outPipe.fileHandleForReading.readabilityHandler = { h in
                let d = h.availableData
                if !d.isEmpty { outBuf.append(d) }
            }
            errPipe.fileHandleForReading.readabilityHandler = { h in
                let d = h.availableData
                if !d.isEmpty { errBuf.append(d) }
            }

            do {
                try proc.run()
            } catch {
                continuation.resume(returning: .failure(.launchFailed("\(error)")))
                return
            }

            let finished = Atomic(false)
            let timeoutTask = DispatchWorkItem {
                if !finished.get() && proc.isRunning {
                    proc.terminate()
                    DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
                        if proc.isRunning { kill(proc.processIdentifier, SIGKILL) }
                    }
                }
            }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timeoutTask)

            proc.terminationHandler = { p in
                finished.set(true)
                timeoutTask.cancel()
                outPipe.fileHandleForReading.readabilityHandler = nil
                errPipe.fileHandleForReading.readabilityHandler = nil
                let trailingOut = (try? outPipe.fileHandleForReading.readToEnd()) ?? nil
                if let trailingOut { outBuf.append(trailingOut) }
                let trailingErr = (try? errPipe.fileHandleForReading.readToEnd()) ?? nil
                if let trailingErr { errBuf.append(trailingErr) }

                let result = AgentRunResult(
                    stdout: String(data: outBuf.get(), encoding: .utf8) ?? "",
                    stderr: String(data: errBuf.get(), encoding: .utf8) ?? "",
                    exitCode: p.terminationStatus,
                    timedOut: p.terminationReason == .uncaughtSignal && p.terminationStatus != 0 && timeoutTask.isCancelled == false
                )
                continuation.resume(returning: .success(result))
            }
        }
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}

private func permissionArgs(for binary: String, skip: Bool) -> [String] {
    guard skip else { return [] }
    switch (binary as NSString).lastPathComponent {
    case "agent": return ["--yolo"]
    case "claude": return ["--dangerously-skip-permissions"]
    default: return []
    }
}

private final class DataBuffer: @unchecked Sendable {
    private var data = Data()
    private let lock = NSLock()
    func append(_ d: Data) { lock.lock(); data.append(d); lock.unlock() }
    func get() -> Data { lock.lock(); defer { lock.unlock() }; return data }
}

private final class Atomic<T>: @unchecked Sendable {
    private var value: T
    private let lock = NSLock()
    init(_ v: T) { value = v }
    func get() -> T { lock.lock(); defer { lock.unlock() }; return value }
    func set(_ v: T) { lock.lock(); value = v; lock.unlock() }
}
