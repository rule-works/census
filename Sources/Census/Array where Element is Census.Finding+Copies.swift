import Package
import Tagged

extension Array where Element == Census.Finding {
    public init(copying places: [Census.Copy.Place], remedies: Census.Finding.Remedies = .none, succession: Census.RFC.Succession = .init([])) {
        var held: [Census.Member.Digest: [Census.Copy.Place]] = [:]
        for place in Set(places) { held[place.copy.digest, default: []].append(place) }
        var findings: [Census.Finding] = []
        for (_, group) in held where Set(group.map(\.repository)).count > 1 {
            let sorted = group.sorted { Self.named($0) < Self.named($1) }
            let unforked = sorted.filter { !Self.isForked($0) }
            let written = Dictionary(grouping: sorted, by: \.copy.words)
            let writtenUnforked = Dictionary(grouping: unforked, by: \.copy.words)
            for place in sorted {
                let isForked = Self.isForked(place)
                let reached = isForked ? sorted : unforked
                let same = (isForked ? written : writtenUnforked)[place.copy.words, default: []]
                let others = same.filter { $0 != place && !succession.relates($0.repository, place.repository) }
                if others.contains(where: { $0.repository != place.repository }) {
                    let detail = "\(place.copy.target): \(place.copy.declaration) has the same body as " + others.map(Self.named).joined(separator: ", ")
                    let remedy: Census.Finding.Remedy =
                        isForked
                        ? .init(kind: .nothing, named: "a fork keeps its upstream's declarations")
                        : remedies.remedy(ofBody: .init(place.copy), over: others.map { .init($0.copy) })
                    findings.append(.init(rule: .bodyCopy, package: place.copy.package, detail: detail, remedy: remedy))
                    continue
                }
                let alike = reached.filter {
                    $0.copy.words != place.copy.words && $0.repository != place.repository && !succession.relates($0.repository, place.repository)
                }
                guard let first = alike.first else { continue }
                let reason = Self.difference(place.copy, first.copy)
                let detail =
                    "\(place.copy.target): \(place.copy.declaration)" + Census.Finding.shapeAlike + alike.map(Self.named).joined(separator: ", ")
                    + "; " + reason
                findings.append(.init(rule: .bodyCopy, package: place.copy.package, detail: detail, remedy: .init(kind: .nothing, named: reason)))
            }
        }
        self = findings
    }

    static func isForked(_ place: Census.Copy.Place) -> Bool {
        place.repository.underlying.lowercased().hasPrefix("rule-forks/")
    }

    static func difference(_ copy: Census.Copy, _ other: Census.Copy) -> String {
        let all = copy.differences(from: other)
        guard !all.isEmpty else { return "what differs is not yet read" }
        let shown = all.prefix(3).joined(separator: ", ")
        return "differs from the first: " + shown + (all.count > 3 ? " and \(all.count - 3) more" : "")
    }

    static func named(_ place: Census.Copy.Place) -> String {
        "\(place.copy.package.underlying) \(place.copy.target.underlying): \(place.copy.declaration)"
    }
}
