public import JSON
import Tagged

extension Census {
    // UNFROZEN: The census's rules; gains a case for each new rule.
    public enum Rule: String, CaseIterable, Hashable, Sendable {
        case packageCycle = "package cycle"
        case duplicatePath = "duplicate path"
        case kindPackage = "kind package"
        case gluePackage = "glue package"
        case unreadManifest = "unread manifest"
        case standardDependency = "standard dependency"
        case extensionsDependency = "extensions dependency"
        case unnamedTrait = "unnamed trait"
        case unneededTrait = "unneeded trait"
        case untraitedPartialDependency = "untraited partial dependency"
        case unconditionedTraitDependency = "unconditioned trait dependency"
        case privateDependency = "private dependency"
        case upstreamFork = "upstream fork"
        case productBoundary = "product boundary"
        case duplicateDownstream = "duplicate downstream"
        case staleFork = "stale fork"
        case missingBaseline = "missing baseline"
        case frozenLayoutChange = "frozen layout change"
        case upstreamTag = "upstream tag"
        case platformLayer = "platform layer"
        case lowerNamespace = "lower namespace"
        case generalBody = "general body"
        case unlinkedParts = "unlinked parts"
        case bodyCopy = "body copy"
        case peerGlue = "peer glue"
        case repeatedPassage = "repeated passage"
        case sharedPassage = "shared passage"
        case lowerPassage = "lower passage"
        case sharedNumber = "shared number"
        case replacedDocument = "replaced document"
        case changedDocument = "changed document"
        case forwarded = "forwarded declaration"
        case relayed = "relayed dependency"
        case unreached = "unreached declaration"
    }
}

extension Census.Rule {
    public static func ordered(_ findings: [Census.Finding]) -> [Census.Finding] {
        func keys(_ finding: Census.Finding) -> (String, String) {
            switch finding.rule {
            case .duplicatePath, .duplicateDownstream: (finding.detail, finding.package.underlying)
            default: (finding.package.underlying, finding.detail)
            }
        }
        func precedes(_ first: String, _ second: String) -> Bool {
            first.utf8.lexicographicallyPrecedes(second.utf8)
        }
        return findings.sorted {
            let (first, second) = (keys($0), keys($1))
            return first.0 == second.0 ? precedes(first.1, second.1) : precedes(first.0, second.0)
        }
    }
}

extension Census.Rule {
    public static let measures: [Self] = [.generalBody, .unlinkedParts, .bodyCopy] + passages

    public static let usage: [Self] = [.forwarded, .relayed, .unreached]

    public static let listed: [Self] = allCases.filter { !usage.contains($0) }

    public static let passages: [Self] = [.repeatedPassage, .sharedPassage, .lowerPassage, .sharedNumber]

    public static let documents: [Self] = [.replacedDocument, .changedDocument]

    public static let ratchets: [Self] = [.unlinkedParts, .bodyCopy]

    public static func judges(_ rule: Self, _ stated: Census.Repository.Class?) -> Bool {
        switch rule {
        case .generalBody: stated.map(Census.Body.classes.contains) ?? false
        case .unlinkedParts: stated.map(Census.Parts.classes.contains) ?? false
        default: true
        }
    }
}

extension Census.Rule: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Rule: JSON.Coded {}
