import Cardinal
public import Tagged

extension Census {
    public struct Graph: Hashable, Sendable {
        public let nodes: [Node]
        public let edges: [Edge]
        public let candidates: [Candidate]
        public let uses: [Use]
        public let executions: [Edge]

        public init(nodes: [Node], edges: [Edge], candidates: [Candidate], uses: [Use] = [], executions: [Edge] = []) {
            self.uses = uses
            self.executions = executions
            self.nodes = nodes
            self.edges = edges
            self.candidates = candidates
        }
    }
}

extension Census.Graph {
    public func findings(of rule: Census.Rule) -> [Census.Finding] { Self.findings(self, of: rule) }

    static func findings(_ graph: Self, of rule: Census.Rule) -> [Census.Finding] {
        switch rule {
        case .packageCycle: graph.cycles

        case .kindPackage:
            graph.kinds.filter { $0.round != nil }.map { .init(rule: .kindPackage, package: $0.package, detail: $0.parent.underlying) }

        case .peerGlue: graph.peerGlue

        case .classDifference: .init(classDifferences: graph)

        case .standardDependency: .init(standardDependencies: graph)

        default: []
        }
    }
}

extension Census.Graph {
    public var peerGlue: [Census.Finding] { .init(peerGlue: self) }
}

extension Census.Graph {
    public var cycles: [Census.Finding] { .init(cycles: self) }
}

extension Census.Graph {
    public var kinds: [Census.Kind] { .init(kinds: self) }
}

extension Census.Graph {
    public var computed: [Census.Revision.ID: Census.Repository.Class] { .init(computed: self) }
}

extension Census.Graph {
    public var depths: [Census.Package.ID: Int] { .init(depths: self) }
}

extension Array where Element == Census.Finding {
    init(cycles graph: Census.Graph) {
        func precedes(_ first: String, _ second: String) -> Bool {
            first.utf8.lexicographicallyPrecedes(second.utf8)
        }
        var package: [Census.Revision.ID: Census.Package.ID] = [:]
        for node in graph.nodes { package[node.revision] = package[node.revision] ?? node.package }
        var witnesses: [Census.Package.ID: [Census.Package.ID: Census.Use]] = [:]
        func rank(_ use: Census.Use) -> String {
            "\(use.traits.isEmpty ? 0 : 1)\(use.tested ? 1 : 0)\u{0}\(use.within)\u{0}\(use.product)\u{0}\(use.traits.joined(separator: ","))"
        }
        for use in graph.uses where use.source != use.target {
            guard let from = package[use.source], let into = package[use.target], from != into else { continue }
            if let held = witnesses[from]?[into], !precedes(rank(use), rank(held)) { continue }
            witnesses[from, default: [:]][into] = use
        }
        let next = witnesses.mapValues { $0.keys.sorted { precedes($0.underlying, $1.underlying) } }
        func shortest(through start: Census.Package.ID) -> [Census.Package.ID]? {
            var before: [Census.Package.ID: Census.Package.ID] = [:]
            var queue = [start]
            var index = 0
            while index < queue.endIndex {
                let from = queue[index]
                index += 1
                for into in next[from] ?? [] {
                    if into == start {
                        var path = [from]
                        while let previous = before[path[path.endIndex - 1]] { path.append(previous) }
                        return path.reversed()
                    }
                    guard before[into] == nil else { continue }
                    before[into] = from
                    queue.append(into)
                }
            }
            return nil
        }
        var seen: Set<[Census.Package.ID]> = []
        var findings: [Census.Finding] = []
        for start in next.keys.sorted(by: { precedes($0.underlying, $1.underlying) }) {
            guard let path = shortest(through: start),
                let least = path.indices.min(by: { precedes(path[$0].underlying, path[$1].underlying) })
            else { continue }
            let cycle = [Census.Package.ID](path[least...] + path[..<least])
            guard seen.insert(cycle).inserted else { continue }
            var detail = cycle[0].underlying
            for (position, from) in cycle.enumerated() {
                let into = cycle[(position + 1) % cycle.count]
                guard let use = witnesses[from]?[into] else { continue }
                let gate = use.traits.isEmpty ? "no trait" : "trait \(use.traits.sorted().joined(separator: ", "))"
                detail += " → \(into.underlying) (target \(use.within), product \(use.product), \(gate))"
            }
            findings.append(.init(rule: .packageCycle, package: cycle[0], detail: detail))
        }
        self = findings
    }
}

extension Array where Element == Census.Kind {
    init(kinds graph: Census.Graph) {
        var package: [Census.Revision.ID: Census.Package.ID] = [:]
        var atom: [Census.Revision.ID: Bool] = [:]
        for node in graph.nodes {
            package[node.revision] = package[node.revision] ?? node.package
            atom[node.revision] = atom[node.revision] ?? (node.class == .atom)
        }
        func bytes(_ revision: Census.Revision.ID) -> String.UTF8View { (package[revision]?.underlying ?? "").utf8 }
        let ordered = Set(graph.candidates)
            .filter { package[$0.kind] != nil && package[$0.parent] != nil && $0.kind != $0.parent }
            .sorted {
                $0.kind == $1.kind
                    ? bytes($0.parent).lexicographicallyPrecedes(bytes($1.parent))
                    : bytes($0.kind).lexicographicallyPrecedes(bytes($1.kind))
            }
        var out: [Census.Revision.ID: Set<Census.Revision.ID>] = [:]
        for edge in graph.edges where edge.source != edge.target { out[edge.source, default: []].insert(edge.target) }

        var folded: [Census.Revision.ID: Census.Revision.ID] = [:]
        var members: [Census.Revision.ID: [Census.Revision.ID]] = [:]
        func representative(_ node: Census.Revision.ID) -> Census.Revision.ID {
            var current = node
            while let next = folded[current] { current = next }
            return current
        }
        func successors(_ node: Census.Revision.ID) -> Set<Census.Revision.ID> {
            var found: Set<Census.Revision.ID> = []
            for member in members[node] ?? [node] {
                for target in out[member] ?? [] {
                    let merged = representative(target)
                    if merged != node { found.insert(merged) }
                }
            }
            return found
        }
        func reaches(_ start: Census.Revision.ID, _ goal: Census.Revision.ID) -> Bool {
            var seen: Set<Census.Revision.ID> = [start]
            var pending = [start]
            while let next = pending.popLast() {
                if next == goal { return true }
                for successor in successors(next) where seen.insert(successor).inserted { pending.append(successor) }
            }
            return false
        }

        var standings: [Census.Candidate: Census.Kind.Standing] = [:]
        var rounds: [Census.Candidate: Cardinal] = [:]
        var round: Cardinal = 0
        var folds = true
        while folds {
            folds = false
            round += 1
            for candidate in ordered where folded[candidate.kind] == nil {
                let (kind, parent) = (candidate.kind, representative(candidate.parent))
                let others = successors(kind).subtracting([parent])
                let standing: Census.Kind.Standing =
                    if parent == kind || others.contains(where: { reaches($0, parent) }) {
                        .cycle
                    } else if atom[parent] == true, others.contains(where: { atom[$0] != true }) {
                        .class
                    } else {
                        .fold
                    }
                standings[candidate] = standing
                guard standing == .fold else { continue }
                folded[kind] = parent
                members[parent, default: [parent]] += members[kind] ?? [kind]
                members[kind] = nil
                rounds[candidate] = round
                folds = true
            }
        }
        self = ordered.compactMap { candidate in
            guard let standing = standings[candidate], let kind = package[candidate.kind], let parent = package[candidate.parent]
            else { return nil }
            if folded[candidate.kind] != nil, rounds[candidate] == nil { return nil }
            return Census.Kind(package: kind, parent: parent, standing: standing, round: rounds[candidate])
        }
    }
}

extension Dictionary where Key == Census.Package.ID, Value == Int {
    init(depths graph: Census.Graph) {
        var package: [Census.Revision.ID: Census.Package.ID] = [:]
        for node in graph.nodes { package[node.revision] = package[node.revision] ?? node.package }
        self.init(depths: package, over: graph.edges)
    }

    init(depths package: [Census.Revision.ID: Census.Package.ID], over edges: [Census.Edge]) {
        var out: [Census.Revision.ID: Set<Census.Revision.ID>] = [:]
        for edge in edges where edge.source != edge.target && package[edge.source] != nil && package[edge.target] != nil {
            out[edge.source, default: []].insert(edge.target)
        }
        var depths: [Census.Package.ID: Int] = [:]
        for (revision, stands) in [Census.Revision.ID: Int](heights: Array(package.keys), over: out) {
            if let id = package[revision] { depths[id] = Swift.max(depths[id] ?? 0, stands) }
        }
        self = depths
    }
}

extension Dictionary where Value == Int {
    public init(heights nodes: [Key], over out: [Key: Set<Key>]) {
        var index: [Key: Int] = [:]
        var low: [Key: Int] = [:]
        var stack: [Key] = []
        var onStack: Set<Key> = []
        var height: [Key: Int] = [:]
        var next = 0
        func visit(_ start: Key) {
            var frames: [(node: Key, successors: [Key], position: Int)] = []
            func open(_ node: Key) {
                index[node] = next
                low[node] = next
                next += 1
                stack.append(node)
                onStack.insert(node)
                frames.append((node, Array(out[node] ?? []), 0))
            }
            open(start)
            while let frame = frames.last {
                if frame.position < frame.successors.count {
                    frames[frames.index(before: frames.endIndex)].position += 1
                    let successor = frame.successors[frame.position]
                    if index[successor] == nil {
                        open(successor)
                    } else if onStack.contains(successor) {
                        low[frame.node] = Swift.min(low[frame.node, default: 0], index[successor, default: 0])
                    }
                    continue
                }
                frames.removeLast()
                if let parent = frames.last { low[parent.node] = Swift.min(low[parent.node, default: 0], low[frame.node, default: 0]) }
                guard low[frame.node] == index[frame.node] else { continue }
                var component: [Key] = []
                while let member = stack.popLast() {
                    onStack.remove(member)
                    component.append(member)
                    if member == frame.node { break }
                }
                let members = Set(component)
                let below = component.flatMap { out[$0] ?? [] }.filter { !members.contains($0) }.compactMap { height[$0] }
                let stands = below.max().map { $0 + 1 } ?? 0
                for member in component { height[member] = stands }
            }
        }
        for node in nodes where index[node] == nil { visit(node) }
        self = height
    }
}

extension Array where Element == Census.Finding {
    init(peerGlue graph: Census.Graph) {
        var package: [Census.Revision.ID: Census.Package.ID] = [:]
        for node in graph.nodes { package[node.revision] = package[node.revision] ?? node.package }
        var out: [Census.Revision.ID: Set<Census.Revision.ID>] = [:]
        for edge in graph.edges where edge.source != edge.target && package[edge.source] != nil && package[edge.target] != nil {
            out[edge.source, default: []].insert(edge.target)
        }
        var reach: [Census.Revision.ID: Set<Census.Revision.ID>] = [:]
        func reached(from start: Census.Revision.ID) -> Set<Census.Revision.ID> {
            if let known = reach[start] { return known }
            var seen: Set<Census.Revision.ID> = []
            var pending = [Census.Revision.ID](out[start] ?? [])
            while let next = pending.popLast() {
                guard seen.insert(next).inserted else { continue }
                pending += out[next] ?? []
            }
            reach[start] = seen
            return seen
        }
        var testing: [Census.Revision.ID: Set<Census.Revision.ID>] = [:]
        for use in graph.uses where use.tested && use.source != use.target {
            testing[use.target, default: []].insert(use.source)
        }
        var found: Set<Census.Finding> = []
        for use in graph.uses where use.source != use.target {
            guard let from = package[use.source], let into = package[use.target] else { continue }
            let beyond = reached(from: use.target).union([use.target])
            for tester in testing[use.source] ?? [] where beyond.contains(tester) {
                guard let dependency = package[tester] else { continue }
                let gate = use.traits.isEmpty ? "" : " behind trait \(use.traits.sorted().joined(separator: ", "))"
                let through = use.tested ? "test target" : "target"
                let detail =
                    "\(through) \(use.within)\(gate) takes \(into.underlying); \(dependency.underlying) tests with it (rule-codes/Issues#213)"
                found.insert(.init(rule: .peerGlue, package: from, detail: detail))
            }
        }
        self = Array(found)
    }
}

extension Census.Graph {
    static func isStandardLibraryExtensions(_ node: Census.Node) -> Bool {
        node.package.underlying.split(separator: "/").last?.lowercased() == "standard-library-extensions"
    }
}

extension Dictionary where Key == Census.Revision.ID, Value == Census.Repository.Class {
    init(computed graph: Census.Graph) {
        var decided: Set<Census.Revision.ID> = []
        var derived: Set<Census.Revision.ID> = []
        for node in graph.nodes {
            if Census.Graph.isStandardLibraryExtensions(node) {
                decided.insert(node.revision)
            } else if [.atom, .composition, .preInstitute].contains(node.class) {
                derived.insert(node.revision)
            }
        }
        var takers: [Census.Revision.ID: [Census.Revision.ID]] = [:]
        var pending: [Census.Revision.ID] = []
        var compositions: Set<Census.Revision.ID> = []
        for edge in graph.edges + graph.executions where edge.source != edge.target && derived.contains(edge.source) {
            if derived.contains(edge.target) {
                takers[edge.target, default: []].append(edge.source)
            } else if !decided.contains(edge.target), compositions.insert(edge.source).inserted {
                pending.append(edge.source)
            }
        }
        while let composition = pending.popLast() {
            for taker in takers[composition] ?? [] where compositions.insert(taker).inserted { pending.append(taker) }
        }
        self = [:]
        for revision in decided { self[revision] = .atom }
        for revision in derived { self[revision] = compositions.contains(revision) ? .composition : .atom }
    }
}

extension Array where Element == Census.Finding {
    init(classDifferences graph: Census.Graph) {
        let computed = graph.computed
        let taken = Census.Graph.taken(graph)
        var findings: Set<Census.Finding> = []
        for node in graph.nodes where node.class == .atom || node.class == .composition {
            guard let found = computed[node.revision], found != node.class else { continue }
            let targets = taken[node.revision] ?? []
            let edge: String
            if found == .composition {
                guard let decides = targets.first(where: { computed[$0.revision] != .atom }) else { continue }
                edge = "takes \(decides.package.underlying) (\((computed[decides.revision] ?? decides.class).rawValue))"
            } else {
                edge =
                    targets.isEmpty
                    ? "takes no library"
                    : "takes only atoms: \(targets.map(\.package.underlying).joined(separator: ", "))"
            }
            findings.insert(
                .init(
                    rule: .classDifference,
                    package: node.package,
                    detail: "\(node.class.rawValue) stated, \(found.rawValue) computed: \(edge)"
                )
            )
        }
        self = Array(findings)
    }

    init(standardDependencies graph: Census.Graph) {
        let computed = graph.computed
        let taken = Census.Graph.taken(graph)
        var findings: Set<Census.Finding> = []
        for node in graph.nodes where node.class == .standard {
            for target in taken[node.revision] ?? [] where target.class != .standard && computed[target.revision] != .atom {
                findings.insert(
                    .init(
                        rule: .standardDependency,
                        package: node.package,
                        detail: "takes \(target.package.underlying) (\((computed[target.revision] ?? target.class).rawValue))"
                    )
                )
            }
        }
        self = Array(findings)
    }
}

extension Census.Graph {
    static func taken(_ graph: Self) -> [Census.Revision.ID: [Census.Node]] {
        var nodes: [Census.Revision.ID: Census.Node] = [:]
        for node in graph.nodes { nodes[node.revision] = nodes[node.revision] ?? node }
        var taken: [Census.Revision.ID: [Census.Revision.ID: Census.Node]] = [:]
        for edge in graph.edges + graph.executions where edge.source != edge.target {
            guard let target = nodes[edge.target] else { continue }
            taken[edge.source, default: [:]][edge.target] = target
        }
        return taken.mapValues { targets in
            targets.values.sorted { $0.package.underlying.utf8.lexicographicallyPrecedes($1.package.underlying.utf8) }
        }
    }
}
