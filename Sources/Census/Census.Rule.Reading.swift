public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Rule {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Reading: Hashable, Sendable {
        public let rule: Census.Rule
        public let read: Cardinal
        @Default([]) public let unread: [Unread]
        @Default(nil) public let at: Time.Instant?
    }
}

extension Census.Rule.Reading {
    @Coded
    @Memberwise
    public struct Unread: Hashable, Sendable {
        public let reason: String
        public let packages: Cardinal
    }
}

extension Census.Rule.Reading {
    public struct Population: Hashable, Sendable {
        public let `class`: Census.Repository.Class?
        public let isCurrent: Bool
        public let isUnread: Bool
        public let packages: Cardinal

        public init(class: Census.Repository.Class?, isCurrent: Bool = true, isUnread: Bool = false, packages: Cardinal) {
            self.class = `class`
            self.isCurrent = isCurrent
            self.isUnread = isUnread
            self.packages = packages
        }
    }

    @Memberwise
    public struct Forks: Hashable, Sendable {
        public let upstream: Bool
        public let matches: Bool
        public let latest: Bool
        public let tagged: Bool
        public let forks: Cardinal
    }

    @Memberwise
    public struct Documents: Hashable, Sendable {
        public let packages: Cardinal
        public let at: Time.Instant?
    }

    public var isRead: Bool { read > 0 }

    public static func served(_ reading: Self) -> Self {
        guard Census.Rule.usage.contains(reading.rule) else { return reading }
        return .init(rule: reading.rule, read: 0, unread: [.init(reason: "only the census command computes it", packages: reading.read)])
    }

    public init(_ rule: Census.Rule, packages: [Population], forks: [Forks], documents: Documents = .init(packages: 0, at: nil)) {
        var read: Cardinal = 0
        var unread: [String: Cardinal] = [:]
        switch rule {
        case .staleFork, .missingBaseline, .upstreamTag:
            for group in forks {
                if let reason = Self.lacking(rule, group) {
                    unread[reason, default: 0] += group.forks
                } else {
                    read += group.forks
                }
            }

        case .replacedDocument, .changedDocument:
            if documents.at == nil, documents.packages > 0 {
                unread["the RFC Editor's index was not read"] = documents.packages
            } else {
                read = documents.packages
            }

        default:
            for group in packages {
                if let judged = Self.classes(rule) {
                    guard let held = group.class else {
                        unread["no class is stated for its repository", default: 0] += group.packages
                        continue
                    }
                    guard judged.contains(held) else { continue }
                }
                if group.isUnread, rule != .unreadManifest {
                    unread["its manifest does not evaluate", default: 0] += group.packages
                } else if !group.isCurrent, Self.needsCurrentReader(rule) {
                    unread["read by an older reader", default: 0] += group.packages
                } else {
                    read += group.packages
                }
            }
        }
        self.init(
            rule: rule,
            read: read,
            unread: unread.sorted { $0.key.utf8.lexicographicallyPrecedes($1.key.utf8) }.map { .init(reason: $0.key, packages: $0.value) },
            at: Census.Rule.documents.contains(rule) ? documents.at : nil
        )
    }

    static func classes(_ rule: Census.Rule) -> [Census.Repository.Class]? {
        switch rule {
        case .packageCycle, .kindPackage, .peerGlue, .lowerNamespace, .duplicatePath, .unreadManifest, .standardDependency,
            .extensionsDependency, .forwarded:
            Census.Repository.Class.libraries

        case .unreached: Census.Repository.Class.libraries + [.product, .host]

        case .gluePackage: Census.Repository.Class.libraries.filter { $0 != .extensions }
        case .duplicateDownstream: Census.Repository.Class.downstream
        case .generalBody: Census.Body.classes
        case .unlinkedParts: Census.Parts.classes

        case .upstreamFork, .productBoundary, .privateDependency, .platformLayer, .frozenLayoutChange, .bodyCopy, .repeatedPassage, .sharedPassage, .lowerPassage,
            .sharedNumber, .unnamedTrait, .unneededTrait,
            .untraitedPartialDependency, .unconditionedTraitDependency, .staleFork, .missingBaseline, .upstreamTag, .relayed, .replacedDocument, .changedDocument:
            nil
        }
    }

    static func needsCurrentReader(_ rule: Census.Rule) -> Bool {
        switch rule {
        case .kindPackage, .lowerNamespace, .duplicatePath, .duplicateDownstream, .frozenLayoutChange, .generalBody, .bodyCopy, .unlinkedParts, .repeatedPassage,
            .sharedPassage, .lowerPassage, .sharedNumber, .forwarded, .relayed, .unreached:
            true

        case .packageCycle, .gluePackage, .unreadManifest, .standardDependency, .extensionsDependency, .unnamedTrait, .unneededTrait, .untraitedPartialDependency,
            .unconditionedTraitDependency, .privateDependency, .upstreamFork, .productBoundary, .staleFork, .missingBaseline, .upstreamTag, .platformLayer, .peerGlue,
            .replacedDocument, .changedDocument:
            false
        }
    }

    static func lacking(_ rule: Census.Rule, _ forks: Forks) -> String? {
        guard forks.upstream else { return "no upstream is stated" }
        if rule == .upstreamTag { return forks.tagged ? nil : "the upstream's tags were not read" }
        guard forks.matches else { return "no matched version is stated" }
        if rule == .missingBaseline { return nil }
        return forks.latest ? nil : "the upstream's newest version was not read"
    }
}

extension Census.Rule.Reading: CustomStringConvertible {
    public var description: String {
        let lacked = unread.map { "\($0.packages) not read: \($0.reason)" }.joined(separator: "; ")
        let dated = at.map { " by the RFC Editor's index of " + Census.Result.Day.date(Census.Result.Day.day(Int64($0.seconds))) } ?? ""
        let counted = isRead ? "\(rule): read \(read)\(dated)" : "\(rule): not read"
        return lacked.isEmpty ? counted : counted + "; " + lacked
    }
}

extension Census.Rule.Reading: JSON.Coded {}
extension Census.Rule.Reading.Unread: JSON.Coded {}
