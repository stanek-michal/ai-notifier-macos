import Foundation

struct DiffResult: Sendable {
    let isDifferent: Bool
    let summary: String
    let links: [URL]
}

final class Differ: Sendable {
    private static let prompt = """
    You are a semantic diff tool. You will be given two reports produced by an AI agent at two different points in time: PREVIOUS and NEW. Your job is to decide whether the NEW report contains meaningfully new signal that the user should be informed about, compared to the PREVIOUS one. Trivial differences in phrasing, ordering, or formatting do NOT count as new signal. Only report changes that reflect actual new information.

    Output format — follow EXACTLY one of these two shapes, with no extra prose before or after:

    If there is no meaningful new signal, output a single line:
    SAME

    If there is meaningful new signal, output:
    DIFFERENT
    <one paragraph summary of what is new, written for a human reader>
    LINKS:
    <url1>
    <url2>

    The LINKS section is optional — include any URLs that appear in the NEW report and relate to the new signal. If there are no relevant URLs, omit the LINKS section entirely. Do not invent URLs.

    Begin.
    """

    func diff(previous: String, new: String, binary: String, workingDirectory: String?, skipPermissions: Bool, timeout: TimeInterval = 300) async -> DiffResult? {
        let fullPrompt = Self.prompt + "\n\nPREVIOUS REPORT:\n\(previous)\n\nNEW REPORT:\n\(new)"
        AppLogger.info("Diff prompt:\n---\n\(fullPrompt)\n---")
        let outcome = await AgentRunner.run(binary: binary, args: ["-p", fullPrompt], workingDirectory: workingDirectory, skipPermissions: skipPermissions, timeout: timeout)
        switch outcome {
        case .failure(let e):
            AppLogger.error("Differ: launch failed: \(e)")
            return nil
        case .success(let r):
            if r.timedOut {
                AppLogger.error("Differ: timed out")
                return nil
            }
            if r.exitCode != 0 {
                AppLogger.error("Differ: exit \(r.exitCode)")
                AppLogger.error("Differ stdout:\n---\n\(r.stdout)\n---")
                AppLogger.error("Differ stderr:\n---\n\(r.stderr)\n---")
                return nil
            }
            AppLogger.info("Diff stdout:\n---\n\(r.stdout)\n---")
            if !r.stderr.isEmpty {
                AppLogger.info("Diff stderr:\n---\n\(r.stderr)\n---")
            }
            return Self.parse(r.stdout)
        }
    }

    static func parse(_ text: String) -> DiffResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return DiffResult(isDifferent: false, summary: "", links: [])
        }
        let lines = trimmed.components(separatedBy: "\n")
        let firstUpper = (lines.first ?? "").uppercased().trimmingCharacters(in: .whitespaces)

        if firstUpper.hasPrefix("SAME") {
            return DiffResult(isDifferent: false, summary: "", links: [])
        }
        if firstUpper.hasPrefix("DIFFERENT") {
            var summaryLines: [String] = []
            var linkLines: [String] = []
            var inLinks = false
            for line in lines.dropFirst() {
                let upper = line.uppercased().trimmingCharacters(in: .whitespaces)
                if upper.hasPrefix("LINKS:") || upper == "LINKS" {
                    inLinks = true
                    continue
                }
                if inLinks {
                    let l = line.trimmingCharacters(in: .whitespaces)
                    if !l.isEmpty { linkLines.append(l) }
                } else {
                    summaryLines.append(line)
                }
            }
            let summary = summaryLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            let urls = linkLines.compactMap { raw -> URL? in
                let cleaned = raw.trimmingCharacters(in: CharacterSet(charactersIn: "-• \t"))
                return URL(string: cleaned)
            }
            return DiffResult(isDifferent: true, summary: summary, links: urls)
        }
        AppLogger.error("Differ: unrecognized output: \(trimmed.prefix(200))")
        return DiffResult(isDifferent: false, summary: "", links: [])
    }
}
