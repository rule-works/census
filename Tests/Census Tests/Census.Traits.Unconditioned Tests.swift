import Census
import Package
import Tagged
import Testing

@Suite struct `Census.Traits.Unconditioned Tests` {
    static let (io, lock): (Census.Package.ID, Census.Package.ID) = ("stack/io", "stack/lock")

    static func traits(
        gates: [Swift.String: [Swift.String]],
        shipped: [Swift.String] = ["IO", "IO Lock"],
        declared: [Census.Trait] = [.init(package: io, name: "Lock")],
        _ requirements: [Census.Requirement]
    ) -> Census.Traits {
        let names = ["IO", "IO Lock", "IO Lock Tests"]
        return Census.Traits(
            dependencies: [`Census.Burden Tests`.located(io, takes: "lock")],
            requirements: requirements,
            targets: names.map { .init(package: io, name: .init($0), path: nil, gates: gates[$0] ?? [], reads: gates[$0] ?? []) }
                + [.init(package: lock, name: "Lock", path: nil)],
            products: shipped.map { .init(package: io, name: .init($0), targets: [.init($0)]) } + [.init(package: lock, name: "Lock", targets: ["Lock"])],
            traits: declared,
            exports: []
        )
    }

    static func takes(_ target: Swift.String, when traits: [Swift.String] = []) -> Census.Requirement {
        `Census.Burden Tests`.takes(io, target, "Lock", from: "lock", when: traits)
    }

    @Test func `a dependency only gated targets take, taken with no condition, is found once per trait`() {
        let traits = Self.traits(gates: ["IO Lock": ["Lock"], "IO Lock Tests": ["Lock"]], [Self.takes("IO Lock"), Self.takes("IO Lock Tests")])
        #expect(
            traits.findings(of: .unconditionedTraitDependency) == [
                .init(rule: .unconditionedTraitDependency, package: "stack/io", detail: "Lock: stack/lock for IO Lock, IO Lock Tests")
            ]
        )
    }

    @Test func `a test target that takes it with no condition is found where the source target carries it`() {
        let traits = Self.traits(
            gates: ["IO Lock": ["Lock"], "IO Lock Tests": ["Lock"]],
            [Self.takes("IO Lock", when: ["Lock"]), Self.takes("IO Lock Tests")]
        )
        #expect(traits.findings(of: .unconditionedTraitDependency).map(\.detail) == ["Lock: stack/lock for IO Lock Tests"])
    }

    @Test func `a dependency every taking target takes under the trait is not found`() {
        let traits = Self.traits(
            gates: ["IO Lock": ["Lock"], "IO Lock Tests": ["Lock"]],
            [Self.takes("IO Lock", when: ["Lock"]), Self.takes("IO Lock Tests", when: ["Lock"])]
        )
        #expect(traits.findings(of: .unconditionedTraitDependency) == [])
    }

    @Test func `a dependency an ungated target also takes is not found`() {
        let traits = Self.traits(gates: ["IO Lock": ["Lock"]], [Self.takes("IO Lock"), Self.takes("IO")])
        #expect(traits.findings(of: .unconditionedTraitDependency) == [])
    }

    @Test func `a target that ships in no product and is taken only under the trait is gated by it`() {
        let within = Census.Requirement(package: Self.io, target: "IO", kind: .target, name: "IO Lock", traits: ["Lock"])
        let traits = Self.traits(gates: [:], shipped: ["IO"], [within, Self.takes("IO Lock")])
        #expect(traits.findings(of: .unconditionedTraitDependency).map(\.detail) == ["Lock: stack/lock for IO Lock"])
        let open = Census.Requirement(package: Self.io, target: "IO", kind: .target, name: "IO Lock")
        #expect(Self.traits(gates: [:], shipped: ["IO"], [open, Self.takes("IO Lock")]).findings(of: .unconditionedTraitDependency) == [])
    }

    @Test func `a trait another trait implies is not found while rule-codes/toolchain-issues#49 is open`() {
        let lock = Census.Trait(package: Self.io, name: "Lock")
        func found(_ other: Swift.String) -> [Swift.String] {
            Self.traits(
                gates: ["IO Lock": ["Lock"]],
                declared: [lock, .init(package: Self.io, name: other, enables: ["Lock"])],
                [Self.takes("IO Lock")]
            )
            .findings(of: .unconditionedTraitDependency).map(\.detail)
        }
        #expect(found("Clock") == [])
        #expect(found("default") == ["Lock: stack/lock for IO Lock"])
    }

    static func fleet(
        _ package: Census.Package.ID,
        takes libraries: [Swift.String],
        traits declared: [Swift.String],
        products: [Swift.String: [Swift.String]],
        gates: [Swift.String: [Swift.String]],
        _ requirements: [(target: Swift.String, product: Swift.String, from: Swift.String, when: [Swift.String])],
        conditioned: [Census.Import] = []
    ) -> Census.Traits {
        let own = Set(requirements.map(\.target))
        return Census.Traits(
            dependencies: libraries.map { `Census.Burden Tests`.located(package, takes: $0) },
            requirements: requirements.map { `Census.Burden Tests`.takes(package, $0.target, $0.product, from: $0.from, when: $0.when) },
            targets: own.sorted().map { .init(package: package, name: .init($0), path: nil, gates: gates[$0] ?? [], reads: gates[$0] ?? []) },
            products: products.flatMap { library, names in
                names.map { .init(package: .init("stack/\(library)"), name: .init($0), targets: [.init($0)]) }
            },
            traits: declared.map { .init(package: package, name: $0) },
            exports: [],
            conditioned: conditioned
        )
    }

    static func found(_ traits: Census.Traits) -> [Swift.String] {
        traits.findings(of: .unconditionedTraitDependency).map(\.detail)
    }

    @Test func `release aa5eb7a, a product taken behind App and behind Command is found under the trait that lacks it`() {
        let traits = Self.fleet(
            "stack/release",
            takes: ["file-system"],
            traits: ["App", "Command"],
            products: ["file-system": ["File System"]],
            gates: [
                "Release Command": ["Command"], "Release App": ["App"], "Release Command Tests": ["Command"],
                "Release App Tests": ["App"],
            ],
            [
                ("Release Command", "File System", "file-system", ["Command"]),
                ("Release App", "File System", "file-system", ["App"]),
                ("Release Command Tests", "File System", "file-system", []),
                ("Release App Tests", "File System", "file-system", ["App"]),
            ]
        )
        #expect(Self.found(traits) == ["Command: stack/file-system for Release Command Tests"])
    }

    @Test func `github-api 5969db7, a product taken behind App and behind CLI is found`() {
        let traits = Self.fleet(
            "stack/github-api",
            takes: ["file-system"],
            traits: ["App", "CLI", "Git", "HTTPClient"],
            products: ["file-system": ["File System"]],
            gates: ["GitHub API App": ["App"], "GitHub API App Tests": ["App"], "GitHub API CLI": ["CLI"]],
            [
                ("GitHub API App", "File System", "file-system", ["App"]),
                ("GitHub API App Tests", "File System", "file-system", []),
                ("GitHub API CLI", "File System", "file-system", ["CLI"]),
            ]
        )
        #expect(Self.found(traits) == ["App: stack/file-system for GitHub API App Tests"])
    }

    @Test func `http-client 47ba4d8, the products Public and Socket both take are found in the tests of each`() {
        let traits = Self.fleet(
            "stack/http-client",
            takes: ["ietf-rfc-1035", "ip-address", "domain-name-system"],
            traits: ["Public", "Socket"],
            products: [
                "ietf-rfc-1035": ["IETF RFC 1035"], "ip-address": ["IP Address"], "domain-name-system": ["Domain Name System"],
            ],
            gates: [
                "HTTP Client Network": ["Socket"], "HTTP Client Public": ["Public"], "HTTP Client Network Tests": ["Socket"],
                "HTTP Client Public Tests": ["Public"],
            ],
            [
                ("HTTP Client Network", "IETF RFC 1035", "ietf-rfc-1035", ["Socket"]),
                ("HTTP Client Network", "IP Address", "ip-address", ["Socket"]),
                ("HTTP Client Network", "Domain Name System", "domain-name-system", ["Socket"]),
                ("HTTP Client Public", "IETF RFC 1035", "ietf-rfc-1035", ["Public"]),
                ("HTTP Client Public", "IP Address", "ip-address", ["Public"]),
                ("HTTP Client Public", "Domain Name System", "domain-name-system", ["Public"]),
                ("HTTP Client Network Tests", "IP Address", "ip-address", []),
                ("HTTP Client Public Tests", "IETF RFC 1035", "ietf-rfc-1035", []),
                ("HTTP Client Public Tests", "IP Address", "ip-address", []),
                ("HTTP Client Public Tests", "Domain Name System", "domain-name-system", []),
            ]
        )
        #expect(
            Self.found(traits) == [
                "Public: stack/domain-name-system for HTTP Client Public Tests; stack/ietf-rfc-1035 for HTTP Client Public Tests; "
                    + "stack/ip-address for HTTP Client Public Tests",
                "Socket: stack/ip-address for HTTP Client Network Tests",
            ]
        )
    }

    static func either(_ condition: Swift.String) -> Census.Traits {
        Self.fleet(
            "stack/operation",
            takes: ["either"],
            traits: ["Walk"],
            products: ["either": ["Either"]],
            gates: [:],
            [("Operation Tests", "Either", "either", [])],
            conditioned: [.init(package: "stack/operation", target: "Operation Tests", module: "Either", condition: condition)]
        )
    }

    @Test func `a product only the gated files of an ungated target import is found`() {
        #expect(Self.found(Self.either("Walk")) == ["Walk: stack/either for Operation Tests"])
        #expect(Self.found(Self.either("Walk && canImport(Darwin)")) == ["Walk: stack/either for Operation Tests"])
        #expect(Self.found(Self.either("os(Linux) && (Walk && !(Syntax))")) == ["Walk: stack/either for Operation Tests"])
    }

    @Test func `a product imported under a condition that does not require the trait is rightly without one`() {
        #expect(Self.found(Self.either("!(Walk)")) == [])
        #expect(Self.found(Self.either("Walk || os(Linux)")) == [])
        #expect(Self.found(Self.either("canImport(Darwin)")) == [])
    }

    @Test func `a condition on one of the traits the imports require is enough`() {
        let traits = Self.fleet(
            "stack/github-api",
            takes: ["http-client"],
            traits: ["App", "HTTPClient"],
            products: ["http-client": ["HTTP Client"]],
            gates: ["GitHub API App": ["App"]],
            [("GitHub API App", "HTTP Client", "http-client", ["HTTPClient"])],
            conditioned: [.init(package: "stack/github-api", target: "GitHub API App", module: "HTTP_Client", condition: "App && HTTPClient")]
        )
        #expect(Self.found(traits) == [])
    }

    @Test func `a product an ungated source target also takes is rightly without a condition`() {
        let traits = Self.fleet(
            "stack/release",
            takes: ["git"],
            traits: ["Command"],
            products: ["git": ["Git"]],
            gates: ["Release Command Tests": ["Command"]],
            [("Release Server", "Git", "git", []), ("Release Command Tests", "Git", "git", [])]
        )
        #expect(Self.found(traits) == [])
    }
}
