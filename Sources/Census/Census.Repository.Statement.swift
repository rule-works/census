public import Git
import Git_JSON
public import JSON
import JSON_Macros
import Version

extension Census.Repository {
    @Coded
    public struct Statement: Hashable, Sendable {
        public var `class`: Census.Repository.Class?
        public var governs: Bool?
        public var readme: String?
        public var vendor: String?
        public var clash: String?
        public var platforms: [String]
        public var embeddedTarget: String?
        public var upstream: String?
        public var matches: String?
        public var baselines: [Baseline]
        public var ci: String?
        public var role: String?
        public var latest: String?
        public var organization: String?
        public var layer: Census.Repository.Layer?
        public var proof: Proof?
        public var differences: [String]?
        public var fallbacks: [String]
        public var tagged: [String]?
        public var names: [String]
        public var later: [Census.RFC.Answer]
        public var exceptions: [Census.Exception]
        public var former: [String]

        public init(
            class: Census.Repository.Class? = nil,
            governs: Bool? = nil,
            readme: String? = nil,
            vendor: String? = nil,
            clash: String? = nil,
            platforms: [String] = [],
            embeddedTarget: String? = nil,
            upstream: String? = nil,
            matches: String? = nil,
            baselines: [Baseline] = [],
            ci: String? = nil,
            role: String? = nil,
            latest: String? = nil,
            organization: String? = nil,
            layer: Census.Repository.Layer? = nil,
            proof: Proof? = nil,
            differences: [String]? = nil,
            fallbacks: [String] = [],
            tagged: [String]? = nil,
            names: [String] = [],
            later: [Census.RFC.Answer] = [],
            exceptions: [Census.Exception] = [],
            former: [String] = []
        ) {
            self.class = `class`
            self.governs = governs
            self.readme = readme
            self.vendor = vendor
            self.clash = clash
            self.platforms = platforms
            self.embeddedTarget = embeddedTarget
            self.upstream = upstream
            self.matches = matches
            self.baselines = baselines
            self.ci = ci
            self.role = role
            self.latest = latest
            self.organization = organization
            self.layer = layer
            self.proof = proof
            self.differences = differences.map { $0.filter { !Self.isFallback($0) } }
            self.fallbacks = (differences ?? []).filter(Self.isFallback) + fallbacks
            self.tagged = tagged
            self.names = names
            self.later = later
            self.exceptions = exceptions
            self.former = former
        }
    }
}

extension Census.Repository.Statement {
    public static func latest(of tags: [String]) -> String? {
        var newest: Version.Semantic?
        for tag in tags {
            let text = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
            guard let version = Version.Semantic(parsing: text), version.prerelease.isEmpty, version.build.isEmpty else { continue }
            if newest.map({ $0 < version }) ?? true { newest = version }
        }
        return newest?.description
    }
}

extension Census.Repository.Statement {
    public var baseline: Git.Object.ID? { baseline(of: matches) }

    public func baseline(of version: String?) -> Git.Object.ID? {
        baselines.first { $0.version == version }?.commit
    }

    mutating func add(_ stated: [Baseline]) {
        for baseline in stated {
            if let index = baselines.firstIndex(where: { $0.version == baseline.version }) {
                baselines[index] = baseline
            } else {
                baselines.append(baseline)
            }
        }
    }
}

extension Census.Repository.Statement {
    public var listed: [String]? {
        get { differences.map { $0 + fallbacks } }
        set {
            differences = newValue.map { $0.filter { !Self.isFallback($0) } }
            fallbacks = (newValue ?? []).filter(Self.isFallback)
        }
    }

    public static func isFallback(_ item: String) -> Bool {
        let marker = "fallback `"
        guard item.hasPrefix(marker) else { return false }
        let rest = item.dropFirst(marker.count)
        return rest.firstIndex(of: "`").map { $0 > rest.startIndex } ?? false
    }
}

extension Census.Repository.Statement {
    public static func differences(readme: String) -> [String]? {
        var found: [String]?
        var item: String?
        var fenced = false
        func close() {
            if let text = item { found?.append(text) }
            item = nil
        }
        for line in readme.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let trimmed = line.drop(while: { $0 == " " || $0 == "\t" })
            if trimmed.hasPrefix("```") {
                fenced.toggle()
                continue
            }
            guard !fenced else { continue }
            if line.hasPrefix("#") {
                close()
                if found != nil { break }
                guard line.hasPrefix("## ") else { continue }
                let heading = line.dropFirst(3).lowercased()
                if heading.hasPrefix("what differs") || heading.hasPrefix("accepted differences") { found = [] }
                continue
            }
            guard found != nil else { continue }
            if line.hasPrefix("- ") || line.hasPrefix("* ") {
                close()
                item = String(line.dropFirst(2).drop(while: { $0 == " " }))
            } else if trimmed.isEmpty {
                close()
            } else if let text = item {
                item = text + " " + trimmed
            }
        }
        close()
        return found
    }
}

extension Census.Repository.Statement: JSON.Coded {}
