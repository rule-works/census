import Package
import Package_Manager_Model
import Product_Macro
public import Tagged

extension Census.Revision {
    // UNFROZEN: The facts read from a revision; gains a field for each new fact.
    @Memberwise
    public struct Facts: Hashable, Sendable {
        public let revision: Census.Revision
        public var `class`: Census.Repository.Class?
        public var description: String?
        public var source: Census.Source?
        public var packages: [Census.Package] = []
        public var dependencies: [Census.Dependency] = []
        public var products: [Census.Product] = []
        public var targets: [Census.Target] = []
        public var declarations: [Census.Declaration] = []
        public var traits: [Census.Trait] = []
        public var requirements: [Census.Requirement] = []
        public var imports: [Census.Import] = []
        public var extensions: [Census.Extension] = []
        public var members: [Census.Member] = []
        public var locks: [Census.Lock] = []
        public var uses: [Census.Member.Use] = []
        public var calls: [Census.Member.Call] = []
        public var references: [Census.Reference] = []
        public var bodies: [Census.Body] = []
        public var parts: [Census.Parts] = []
        public var passages: [Census.Passage] = []
        public var mentions: [Census.Mention] = []
        public var failures: [Census.Failure] = []
    }
}

extension Census.Revision.Facts {
    public static let version: Version = 24

    public typealias Version = Tagged<Census.Revision.Facts, Int>
}

extension Census.Revision.Facts {
    public var exposed: Set<Census.Revision.Exposed> { .init(exposed: self) }
}

extension Set where Element == Census.Revision.Exposed {
    init(exposed facts: Census.Revision.Facts) {
        var edges: [Census.Revision.Exposed: [Census.Revision.Exposed]] = [:]
        for dependency in facts.requirements where dependency.kind == .target {
            edges[.init(package: dependency.package, target: dependency.target), default: []]
                .append(.init(package: dependency.package, target: .init(dependency.name)))
        }
        let hosted = Set(facts.targets.filter { $0.kind == .macro || $0.kind == .plugin }.map { Census.Revision.Exposed(package: $0.package, target: $0.name) })
        var reached: Set<Census.Revision.Exposed> = []
        var pending: [Census.Revision.Exposed] = []
        for product in facts.products {
            guard case .library = product.kind else { continue }
            pending += product.targets.map { .init(package: product.package, target: $0) }
        }
        while let next = pending.popLast() {
            guard !hosted.contains(next), reached.insert(next).inserted else { continue }
            pending += edges[next] ?? []
        }
        self = reached
    }
}
