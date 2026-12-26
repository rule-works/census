public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Finding: Hashable, Sendable {
        public let rule: Census.Rule
        public let package: Census.Package.ID
        public let detail: String
        public var verdict: Census.Verdict? = nil
        public var remedy: Remedy? = nil
        public var move: Census.Finding.Move? = nil
    }
}

extension Census.Finding {
    public var isJudged: Bool { verdict.map { $0.judgement != .exception } ?? false }

    public var repository: Census.Repository.ID { .init(package.underlying.split(separator: "/").prefix(2).joined(separator: "/")) }

    public var isForkCopy: Bool { rule == .bodyCopy && repository.underlying.lowercased().hasPrefix("rule-forks/") }

    static let shapeAlike = " has the same shape as "

    public var isSameShape: Bool { rule == .bodyCopy && detail.contains(Self.shapeAlike) }

    public var isUnrepairable: Bool { rule == .bodyCopy && remedy?.isUnrepairable == true }

    public var isApart: Bool { isSameShape || isUnrepairable }

    public var cycle: [Census.Package.ID] {
        guard rule == .packageCycle else { return [] }
        return detail.split(separator: " → ").dropLast().map { step in Census.Package.ID(String(step.prefix { $0 != " " })) }
    }
}

extension Census.Finding: JSON.Coded {}

extension Census.Finding {
    public init?(of package: Census.Package.ID, in succession: Census.RFC.Succession, answered answers: [Census.RFC.Answer]) {
        let answered = Set(answers.map(\.document))
        var isReplaced = false
        var sentences: [String] = []
        for document in [Census.RFC](named: package) {
            let open = succession.later(than: document).filter { !answered.contains($0.document) }
            let parts = Census.RFC.Relation.allCases.compactMap { relation in
                let named = open.filter { $0.relation == relation }.map(\.description)
                return named.isEmpty ? nil : "\(relation) by " + named.joined(separator: ", ")
            }
            guard !parts.isEmpty else { continue }
            if open.contains(where: { $0.relation == .replaced }) { isReplaced = true }
            sentences.append("\(document) was " + parts.joined(separator: " and "))
        }
        guard !sentences.isEmpty else { return nil }
        self.init(rule: isReplaced ? .replacedDocument : .changedDocument, package: package, detail: sentences.joined(separator: "; "))
    }
}
