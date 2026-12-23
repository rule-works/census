public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Worklist {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Item: Hashable, Sendable {
        public let source: Source
        public let package: Census.Package.ID
        public let detail: String
        @Default(nil) public let verdict: Census.Verdict?
        @Default(nil) public let remedy: Census.Finding.Remedy?
    }
}

extension Census.Worklist.Item {
    public init(_ finding: Census.Finding) {
        self.init(source: .rule(finding.rule), package: finding.package, detail: finding.detail, verdict: finding.verdict, remedy: finding.remedy)
    }

    public init(_ found: Census.Signal.Found) {
        self.init(source: .signal(found.signal), package: .init(found.repository.underlying), detail: "\(found.kind): \(found.detail)")
    }

    public var rule: Census.Rule? { Census.Rule(item: self) }

    public var signal: Census.Signal? { Census.Signal(item: self) }

    public var action: String { String(action: self) }
}

extension Census.Rule {
    init?(item: Census.Worklist.Item) {
        guard case .rule(let rule) = item.source else { return nil }
        self = rule
    }
}

extension Census.Signal {
    init?(item: Census.Worklist.Item) {
        guard case .signal(let signal) = item.source else { return nil }
        self = signal
    }
}

extension String {
    init(action item: Census.Worklist.Item) {
        self =
            switch item.source {
            case .rule(let rule): item.remedy?.description ?? Census.Rule.Action(rule).description
            case .signal(let signal): Census.Signal.Action(signal).description
            }
    }
}

extension Census.Worklist.Item: JSON.Coded {}
