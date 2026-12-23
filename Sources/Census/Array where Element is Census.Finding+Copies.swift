import Package
import Tagged

extension Array where Element == Census.Finding {
    public init(copying places: [Census.Copy.Place], remedies: Census.Finding.Remedies = .none) {
        var held: [Census.Member.Digest: [Census.Copy.Place]] = [:]
        for place in Set(places) { held[place.copy.digest, default: []].append(place) }
        var findings: [Census.Finding] = []
        for (_, group) in held where Set(group.map(\.repository)).count > 1 {
            let sorted = group.sorted { Self.named($0) < Self.named($1) }
            for place in sorted {
                let others = sorted.filter { $0 != place }.map(Self.named)
                let detail = "\(place.copy.target): \(place.copy.declaration) has the same body as " + others.joined(separator: ", ")
                let remedy = remedies.remedy(for: .init(place.copy), over: sorted.filter { $0 != place }.map { .init($0.copy) })
                findings.append(.init(rule: .bodyCopy, package: place.copy.package, detail: detail, remedy: remedy))
            }
        }
        self = findings
    }

    static func named(_ place: Census.Copy.Place) -> String {
        "\(place.copy.package.underlying) \(place.copy.target.underlying): \(place.copy.declaration)"
    }
}
