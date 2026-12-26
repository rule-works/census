#if Reader && Store && Rules
    import Cardinal
    import Census
    import Census_Inventory
    import Census_Rules
    import Census_Store
    import Census_Test_Support
    import Git
    import GitHub_API
    import Package
    import Package_Manager
    import Package_Manager_Model
    import Path
    import SQLite
    import SQLite_SQL
    import Tagged
    import Testing
    import Text
    import Time
    import Version

    @testable import Census_Reader

    @Suite(.timeLimit(.minutes(1))) struct `Census.Reader.Assembly Tests` {
        static func assembly() throws -> Census.Reader.Assembly {
            let commit = try #require(Git.Object.ID(rawValue: "000000000000000000000000000000000000000b"))
            let target = Package.Manifest.Target(name: "Beta", kind: .regular)
            let sources = Census.Reader.Sources(package: 0, manifest: target, path: "Sources/Beta", files: ["Beta.swift"])
            let manifest = Census.Reader.Manifest(
                id: "invented/swift-alpha-beta",
                repository: "invented/swift-alpha-beta",
                evaluation: .init(
                    name: "swift-alpha-beta",
                    toolsVersion: .init(major: 6, minor: 4, patch: 0),
                    products: [.init(name: "Beta", kind: .library(.automatic), targets: ["Beta"])],
                    targets: [target]
                ),
                sources: [sources]
            )
            let source = """
                public enum Beta {
                    public struct Gamma<Element> {
                        var elements: [Element]
                    }
                }
                extension Beta.Gamma: Sendable where Element: Sendable {
                    public func delta(_ other: Beta.Gamma<Element>, limit: Int) -> Beta { .init() }
                }
                """
            let file = try #require(Census.Reader.file("Sources/Beta/Beta.swift"))
            let facts = Census.Reader.Walker.facts(
                source: source,
                at: .init(package: "invented/swift-alpha-beta", target: "Beta", file: file)
            )
            return .init(
                root: "/invented",
                revisions: [
                    .init(
                        revision: .init(
                            repository: .init(
                                id: "invented/swift-alpha-beta",
                                origin: .init(owner: "invented", name: "swift-alpha-beta"),
                                organization: "invented"
                            ),
                            commit: commit
                        )
                    ),
                    .init(
                        revision: .init(
                            repository: .init(id: "invented/.github", origin: .init(owner: "invented", name: ".github"), organization: "invented"),
                            commit: commit
                        )
                    ),
                ],
                manifests: [manifest],
                sources: [sources],
                files: [(0, "Beta.swift", facts)],
                failures: [(package: "invented/swift-alpha-beta/Examples", reason: "invented")]
            )
        }

        static func shared(
            dependingOnBox depends: Swift.Bool,
            written: [Swift.String] = [
                "public struct Shared {\n    public struct Storage {}\n}\nextension Shared {\n    public func store() { _ = Storage() }\n}\n",
                "public struct Box {}\npublic struct Shared<Storage> {}\n",
            ]
        ) throws -> Census.Reader.Assembly {
            let commit = try #require(Git.Object.ID(rawValue: "000000000000000000000000000000000000000b"))
            let box = Package.Manifest.Target(name: "Box", kind: .regular)
            let shared = Package.Manifest.Target(name: "Shared", kind: .regular, dependencies: depends ? [.byName("Box")] : [])
            let sources = [
                Census.Reader.Sources(package: 0, manifest: shared, path: "Sources/Shared", files: ["Shared.swift"]),
                Census.Reader.Sources(package: depends ? 0 : 1, manifest: box, path: "Sources/Box", files: ["Box.swift"]),
            ]
            let ids: [Census.Package.ID] = depends ? ["invented/swift-shared"] : ["invented/swift-shared", "invented/swift-box"]
            let manifests = ids.enumerated().map { offset, id in
                Census.Reader.Manifest(
                    id: id,
                    repository: Census.Repository.ID(id.underlying),
                    evaluation: .init(
                        name: .init(id.underlying),
                        toolsVersion: .init(major: 6, minor: 4, patch: 0),
                        products: [],
                        targets: depends ? [shared, box] : [offset == 0 ? shared : box]
                    ),
                    sources: sources.filter { $0.package == offset }
                )
            }
            let files = try written.enumerated().map { index, source in
                let name = index == 0 ? "Shared" : "Box"
                let file = try #require(Census.Reader.file("Sources/\(name)/\(name).swift"))
                let facts = Census.Reader.Walker.facts(
                    source: source,
                    at: .init(package: ids[sources[index].package], target: .init(name), file: file)
                )
                return (index, "\(name).swift", Optional(facts))
            }
            return .init(
                root: "/invented",
                revisions: ids.map { id in
                    .init(
                        revision: .init(
                            repository: .init(
                                id: .init(id.underlying),
                                origin: .init(owner: "invented", name: .init(id.underlying.split(separator: "/")[1].description)),
                                organization: "invented"
                            ),
                            commit: commit
                        )
                    )
                },
                manifests: manifests,
                sources: sources,
                files: files,
                failures: []
            )
        }

        @Test func `a generic parameter in a target the reference cannot see hides no type`() throws {
            let (reading, _) = try Self.shared(dependingOnBox: false).reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            #expect(reading.resolved.map(\.type.description).contains("Shared.Storage"))
        }

        @Test func `the own target's type is meant before a namesake in a dependency`() throws {
            let (reading, _) = try Self.shared(dependingOnBox: true).reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            #expect(reading.resolved.map(\.type.description).contains("Shared.Storage"))
        }

        @Test func `a module selector from outside the fleet means no type of the fleet`() throws {
            let written = [
                "extension Swift::Set {\n    public func framed() {}\n}\nextension Swift::Set.Framed {\n    public func kept() {}\n}\nextension Box::Set {\n    public func boxed() {}\n}\n",
                "public struct Set {}\nextension Swift::Set {\n    public struct Framed {}\n}\n",
            ]
            let (reading, _) = try Self.shared(dependingOnBox: true, written: written).reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            let extended = reading.resolved.filter { $0.target == "Shared" && $0.position == .extension }
            #expect(extended.map(\.type.description) == ["Set", "Set.Framed"])
            #expect(extended.map(\.count) == [1, 1])
        }

        @Test func `what was read is assembled into the census's own values`() throws {
            let (reading, summary) = try Self.assembly().reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            let facts = try #require(reading.revisions.first)
            #expect(facts.packages == [.init(id: "invented/swift-alpha-beta", name: "swift-alpha-beta", tools: .init(major: 6, minor: 4, patch: 0))])
            #expect(facts.products == [.init(package: "invented/swift-alpha-beta", name: "Beta", targets: ["Beta"])])
            #expect(facts.targets == [.init(package: "invented/swift-alpha-beta", name: "Beta", path: Census.Reader.file("Sources/Beta"), files: 1, lines: 8)])
            #expect(facts.declarations.map(\.path) == [["Beta"], ["Beta", "Gamma"]])
            #expect(facts.declarations.map(\.generics) == [[], ["Element"]])
            #expect(facts.declarations.map(\.file.string) == ["Sources/Beta/Beta.swift", "Sources/Beta/Beta.swift"])
            #expect(facts.extensions.map(\.extended) == [["Beta", "Gamma"]])
            #expect(facts.extensions.map(\.conformances) == [["Sendable"]])
            #expect(facts.members.map(\.name) == ["elements", "delta(_:limit:)"])
            #expect(facts.members.map(\.parameters) == [[], ["Beta.Gamma<Element>", "Int"]])
            #expect(facts.failures == [.init(package: "invented/swift-alpha-beta/Examples", reason: "invented")])
            #expect(reading.resolved.map(\.type.description).sorted() == ["Beta", "Beta.Gamma", "Beta.Gamma"])
            #expect(reading.resolved.allSatisfy { $0.declaring == .init(package: "invented/swift-alpha-beta", target: "Beta") })
            #expect(reading.unresolved.map(\.written.description).sorted() == ["Element", "Int", "Sendable"])
            #expect(summary.types == 2)
            #expect(summary.members == 2)
            #expect(summary.failures == 1)
        }

        @Test func `a reading is exported as flat tables, a path dotted and a list joined`() throws {
            let (reading, _) = try Self.assembly().reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            let tables = Census.Inventory.Tables(reading)
            #expect(
                Swift.String(decoding: tables.bytes(of: .members), as: Swift.UTF8.self) == """
                    [
                    {"package":"invented/swift-alpha-beta","target":"Beta","owner":"Beta.Gamma","in_extension":false,"kind":"var","name":"elements","access":"internal","static":false,"mutating":false,"async":false,"throws":"","generic_parameters":"","parameters":0,"parameter_types":"","parameter_names":"","parameter_defaults":"","result":"[Element]","stored":true,"logic":false,"written_out":false,"literal":false,"digest":"","condition":"","file":"Sources/Beta/Beta.swift","line":3,"last_line":3},
                    {"package":"invented/swift-alpha-beta","target":"Beta","owner":"Beta.Gamma","in_extension":true,"kind":"func","name":"delta(_:limit:)","access":"public","static":false,"mutating":false,"async":false,"throws":"","generic_parameters":"","parameters":2,"parameter_types":"Beta.Gamma<Element>, Int","parameter_names":"other,limit","parameter_defaults":"\\n","result":"Beta","stored":false,"logic":true,"written_out":false,"literal":false,"digest":"","condition":"","file":"Sources/Beta/Beta.swift","line":7,"last_line":7}
                    ]

                    """
            )
            #expect(Swift.String(decoding: tables.bytes(of: .traits), as: Swift.UTF8.self) == "[\n]\n")
            let imported = try Census.Run.Reading(tables, name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            #expect(imported == reading)
        }

        @Test func `a package in no repository is refused`() throws {
            var assembly = try Self.assembly()
            assembly.manifests[0].repository = ""
            #expect(throws: Census.Reader.Error.unversioned("invented/swift-alpha-beta")) {
                try assembly.reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            }
        }

        @Test func `a reading is ingested as it is, and the rules answer over it`() async throws {
            let (reading, _) = try Self.assembly().reading(name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            try await store.state(classes: [("invented/swift-alpha-beta", .atom), ("invented/.github", .control)])
            _ = try await store.ingest(reading)
            let findings = try await Census.Rules(database).findings()
            #expect(findings == [.init(rule: .unreadManifest, package: "invented/swift-alpha-beta/Examples", detail: "invented")])
        }
    }
#endif
