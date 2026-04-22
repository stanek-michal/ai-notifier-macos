import Foundation

final class Poller: @unchecked Sendable {
    private let settings: AppSettings
    private let differ: Differ
    private let onSignal: @Sendable (NotificationItem) -> Void
    private let onStatus: @Sendable (PollStatus) -> Void

    private var task: Task<Void, Never>?
    private let lock = NSLock()
    private var lastOutput: String?
    private var isFirstTick = true
    private var manualTrigger = AsyncStream<Void>.Continuation?.none
    private var manualStream: AsyncStream<Void>!

    init(settings: AppSettings, differ: Differ,
         onSignal: @escaping @Sendable (NotificationItem) -> Void,
         onStatus: @escaping @Sendable (PollStatus) -> Void) {
        self.settings = settings
        self.differ = differ
        self.onSignal = onSignal
        self.onStatus = onStatus
        self.manualStream = AsyncStream<Void> { cont in
            self.manualTrigger = cont
        }
    }

    func start() {
        task = Task.detached { [weak self] in
            guard let self else { return }
            await self.runLoop()
        }
    }

    func stop() {
        task?.cancel()
        manualTrigger?.finish()
    }

    func pollNow() {
        manualTrigger?.yield(())
    }

    private func runLoop() async {
        while !Task.isCancelled {
            await tick()
            let snapshot = await MainActor.run { self.settings.snapshot() }
            let interval = max(30, snapshot.pollIntervalSeconds)
            await waitForNextTick(seconds: interval)
        }
    }

    private func waitForNextTick(seconds: Double) async {
        let sleepTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        }
        let manualTask = Task { [weak self] in
            guard let stream = self?.manualStream else { return }
            for await _ in stream {
                return
            }
        }
        _ = await withTaskGroup(of: Void.self) { group in
            group.addTask { _ = await sleepTask.value }
            group.addTask { _ = await manualTask.value }
            await group.next()
            group.cancelAll()
        }
    }

    private func tick() async {
        let snap = await MainActor.run { self.settings.snapshot() }
        guard !snap.pollPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            AppLogger.info("Tick skipped: empty prompt")
            return
        }
        guard !snap.binaryPath.trimmingCharacters(in: .whitespaces).isEmpty else {
            AppLogger.error("Tick skipped: empty command")
            onStatus(.error)
            return
        }

        onStatus(.running)
        AppLogger.info("Tick: running poll agent in \(snap.projectFolder)")
        let outcome = await AgentRunner.run(
            binary: snap.binaryPath,
            args: ["-p", snap.pollPrompt],
            workingDirectory: snap.projectFolder,
            timeout: 300
        )

        switch outcome {
        case .failure(let e):
            AppLogger.error("Poll launch failed: \(e)")
            onStatus(.error)
            return
        case .success(let r):
            if r.timedOut {
                AppLogger.error("Poll timed out")
                onStatus(.error)
                return
            }
            if r.exitCode != 0 {
                AppLogger.error("Poll exit \(r.exitCode); stderr=\(r.stderr.prefix(500))")
                onStatus(.error)
                return
            }
            let output = r.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            if output.isEmpty {
                AppLogger.error("Poll returned empty stdout")
                onStatus(.error)
                return
            }
            await handlePollOutput(output, binary: snap.binaryPath, workingDirectory: snap.projectFolder)
            onStatus(.ok)
        }
    }

    private func consumeState(newOutput: String) -> (first: Bool, previous: String?) {
        lock.lock()
        defer { lock.unlock() }
        let first = isFirstTick
        let previous = lastOutput
        isFirstTick = false
        lastOutput = newOutput
        return (first, previous)
    }

    private func handlePollOutput(_ output: String, binary: String, workingDirectory: String) async {
        let (first, previous) = consumeState(newOutput: output)

        if first {
            let item = NotificationItem(
                title: "Initial report",
                summary: output,
                links: extractURLs(from: output)
            )
            onSignal(item)
            return
        }

        guard let previous else {
            return
        }

        AppLogger.info("Tick: running diff")
        guard let result = await differ.diff(previous: previous, new: output, binary: binary, workingDirectory: workingDirectory) else {
            AppLogger.error("Diff failed; skipping")
            return
        }
        if result.isDifferent {
            let summary = result.summary.isEmpty ? output : result.summary
            let links = result.links.isEmpty ? extractURLs(from: output) : result.links
            onSignal(NotificationItem(title: "New signal", summary: summary, links: links))
        } else {
            AppLogger.info("Diff: SAME")
        }
    }

    private func extractURLs(from text: String) -> [URL] {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return [] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        var urls: [URL] = []
        var seen = Set<String>()
        detector.enumerateMatches(in: text, options: [], range: range) { match, _, _ in
            if let url = match?.url, seen.insert(url.absoluteString).inserted {
                urls.append(url)
            }
        }
        return urls
    }
}
