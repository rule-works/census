extension Census {
    public struct Judged: Hashable, Sendable {
        public var findings: [Census.Finding]
        public var exceptions: [Census.Finding]

        public init(findings: [Census.Finding], exceptions: [Census.Finding] = []) {
            self.findings = findings
            self.exceptions = exceptions
        }
    }
}

extension Census.Judged {
    public init(_ found: [Census.Finding], by verdicts: [Census.Verdict], open: Set<String>) {
        var held: [Census.Verdict.Report: [String: Census.Verdict]] = [:]
        for verdict in verdicts { held[verdict.report, default: [:]][verdict.key] = verdict }
        self.init(findings: [])
        for var finding in found {
            if let report = Census.Verdict.Report(finding.rule), let known = held[report] {
                finding.verdict = known[Census.Verdict.key(finding: finding)]
            }
            if let verdict = finding.verdict, verdict.isExcepting(open) {
                exceptions.append(finding)
            } else {
                findings.append(finding)
            }
        }
    }
}

extension Census.Verdict {
    public func isExcepting(_ open: Set<String>) -> Bool {
        judgement == .exception && (issue.map { open.contains($0.description.lowercased()) } ?? false)
    }
}
