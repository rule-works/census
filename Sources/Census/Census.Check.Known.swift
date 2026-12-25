public import Sweep

extension Census.Check {
    public struct Known: Hashable, Sendable {
        public let original: [String]
        public let accepted: [String]

        public init(original: [String] = [], accepted: [String] = []) {
            self.original = original
            self.accepted = accepted
        }
    }
}

extension Census.Check.Known {
    public init(differences: [String], original: [String] = []) {
        let marker = "test `"
        self.init(
            original: original,
            accepted: differences.compactMap { item in
                guard item.hasPrefix(marker) else { return nil }
                let rest = item.dropFirst(marker.count)
                return rest.firstIndex(of: "`").map { String(rest[..<$0]) }
            }
        )
    }

    public func holds(_ test: String) -> Bool {
        let named = Self.parts(test)
        return (original + accepted).contains { held in
            let known = Self.parts(held)
            let shared = min(named.count, known.count)
            return shared > 1 && named.suffix(shared) == known.suffix(shared)
        }
    }

    private static func parts(_ test: String) -> [Substring] {
        test.split { $0 == "." || $0 == "/" }
    }
}

extension Census.Check {
    public func judged(failing unpassed: [Sweep::Sweep.Unpassed]?, against known: Known) -> Self {
        guard state == .red, kind.isPlatform, let unpassed else { return self }
        let failed = unpassed.filter { $0.outcome == .failed }.map(\.test)
        guard !failed.isEmpty, failed.allSatisfy(known.holds) else { return self }
        let text = "fails in the original too, or is listed in the README: \(failed.joined(separator: ", "))"
        return .init(
            repository: repository,
            head: head,
            kind: kind,
            state: .green,
            since: since,
            detail: text,
            tests: tests,
            passed: passed,
            untested: untested,
            outcome: .passed,
            ground: .init(cause: .original, name: text),
            run: run,
            at: at
        )
    }
}

extension Census.Check.Kind {
    public var originals: [Self] {
        switch self {
        case .linux, .linuxRelease, .linuxDefault: [.linux, .linuxRelease, .linuxDefault]
        case .macos, .ios, .tvos, .watchos, .visionos: [.macos, .ios, .tvos, .watchos, .visionos]
        case .windows: [.windows]
        case .embedded, .allocations, .validate, .hops, .hidden, .interface, .coverage, .conformances, .laws, .settings, .readme, .lint, .growth, .replay: []
        }
    }
}
