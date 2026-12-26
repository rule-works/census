import Product_Macro

extension Census {
    @Memberwise
    public struct Judged: Hashable, Sendable {
        public var findings: [Census.Finding]
        public var exceptions: [Census.Finding] = []
        public var sameShapes: [Census.Finding] = []
        public var apart: [Census.Finding] = []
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
            if finding.isSameShape {
                sameShapes.append(finding)
            } else if finding.isUnrepairable {
                apart.append(finding)
            } else if let verdict = finding.verdict, verdict.isExcepting(open) {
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
