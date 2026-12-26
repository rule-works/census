#if Store && Rules
    public import Cardinal
    public import Census
    import Census_Rules
    import Census_Store
    public import ISO_9075_3
    import Tagged
    import Git
    import GitHub_API
    import Package
    import Package_Manager_Model
    import Path
    import Text
    import Time
    import Version

    extension Census.Laws {
        public struct Case: Sendable {
            public let law: String
            public let reading: Census.Run.Reading
            public let placements: [Census.Placement]
            public let rules: [Census.Rule]
            public let expected: [Census.Finding]
            public let ordered: Bool
            public let packages: Cardinal?
            public let kinds: [Census.Kind]?

            public init(
                _ law: String,
                _ reading: Census.Run.Reading,
                placing placements: [Census.Placement] = [],
                asking rules: [Census.Rule] = Census.Rule.listed,
                finds expected: [Census.Finding],
                ordered: Bool = true,
                packages: Cardinal? = nil,
                kinds: [Census.Kind]? = nil
            ) {
                self.law = law
                self.reading = reading
                self.placements = placements
                self.rules = rules
                self.expected = expected
                self.ordered = ordered
                self.packages = packages
                self.kinds = kinds
            }
        }
    }

    extension Census.Laws.Case: CustomStringConvertible {
        public var description: String { law }
    }

    extension Census.Laws {
        public static func violations<Database: ISO.`9075`.`3`.Database>(
            of case: Case,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            let (reading, rules, placements) = (`case`.reading, `case`.rules, `case`.placements)
            let (findings, packages, kinds) = try await database.withRollback { connection throws(ISO.`9075`.`3`.Error) -> ([Census.Finding], Cardinal, [Census.Kind]) in
                if !placements.isEmpty {
                    let owners = placements.map(\.repository.owner).reduce(into: [GitHub.API.Owner.Login]()) { owners, owner in
                        if !owners.contains(owner) { owners.append(owner) }
                    }
                    _ = try Census.Query.Placing(.init(owners: owners, placements: placements, at: reading.at, complete: true)).run(connection)
                }
                let ingestion = try Census.Query.Ingesting(reading).run(connection)
                return (
                    try Census.Query.Findings(of: rules, in: ingestion.run).run(connection),
                    try Census.Query.Tally().run(connection).packages,
                    try Census.Query.Kinds(in: ingestion.run).run(connection)
                )
            }
            var violations: [Violation] = []
            let same = `case`.ordered ? findings == `case`.expected : Set(findings) == Set(`case`.expected)
            if !same || findings.count != `case`.expected.count {
                violations.append(.init(law: `case`.law, expected: "\(`case`.expected)", actual: "\(findings)"))
            }
            if let expected = `case`.packages, packages != expected {
                violations.append(.init(law: "\(`case`.law): packages stored", expected: "\(expected)", actual: "\(packages)"))
            }
            if let expected = `case`.kinds, kinds != expected {
                violations.append(.init(law: "\(`case`.law): kinds", expected: "\(expected)", actual: "\(kinds)"))
            }
            return violations
        }
    }

    extension Census.Laws.Case {
        public static var all: [Self] {
            (fleets + nesting + shapes + edges + peerGlue + duplicates + glue + kinds + manifests + spelling + classes + computing
                + [order] + privacy + layering + lowering + bodies + parts + copies + passages + remedies).map(\.normalized)
                + traits
        }

        var normalized: Self { .init(normalizing: self) }

        init(normalizing original: Self) {
            func precedes(_ first: Census.Package.ID, _ second: Census.Package.ID) -> Bool {
                first.underlying.utf8.lexicographicallyPrecedes(second.underlying.utf8)
            }
            let (rules, expected) = (original.rules, original.expected)
            self.init(
                original.law,
                original.reading,
                placing: original.placements,
                asking: rules,
                finds: original.ordered ? rules.flatMap { rule in Census.Rule.ordered(expected.filter { $0.rule == rule }) } : expected,
                ordered: original.ordered,
                packages: original.packages,
                kinds: original.kinds?.sorted {
                    $0.package == $1.package ? precedes($0.parent, $1.parent) : precedes($0.package, $1.package)
                }
            )
        }

        static var order: Self {
            var reading = Census.Run.Reading.sound
            reading.revisions += [
                Census.Laws.library(.atom, "ab", products: ["AB"], targets: ["AB"], types: ["AB", "Gamma.Delta"]),
                Census.Laws.library(.atom, "a-c", products: ["A C"], targets: ["A C"], types: ["AC", "Gamma.Delta"]),
            ]
            return .init(
                "findings come in the order of their bytes, whatever collation the database was made with",
                reading,
                finds: [
                    .init(rule: .duplicatePath, package: Census.Laws.package("a-c"), detail: "Gamma.Delta"),
                    .init(rule: .duplicatePath, package: Census.Laws.package("ab"), detail: "Gamma.Delta"),
                ]
            )
        }

        static var fleets: [Self] {
            Census.Rule.listed.map { rule in
                .init(
                    "a rule finds nothing in the sound fleet: \(rule.rawValue)",
                    .sound,
                    placing: Census.Run.Reading.Sound.placements,
                    asking: [rule],
                    finds: []
                )
            }
                + Census.Rule.listed.map { rule in
                    .init(
                        "a rule finds what breaks it in the unsound fleet: \(rule.rawValue)",
                        .unsound,
                        placing: Census.Run.Reading.Unsound.placements,
                        asking: [rule],
                        finds: Census.Run.Reading.Unsound.findings.filter { $0.rule == rule }
                    )
                }
        }

        static var classes: [Self] {
            var outside = Census.Run.Reading.unsound
            outside.revisions.removeAll { $0.revision.repository.id != Census.Repository.ID(Census.Laws.package("alpha").underlying) }

            var twice = Census.Run.Reading.unsound
            twice.revisions.removeAll { $0.revision.repository.id == Census.Repository.ID(Census.Laws.package("alpha-beta").underlying) }
            twice.revisions[1].declarations.append(
                .init(
                    package: Census.Laws.package("gamma"),
                    target: "Gamma",
                    path: "Alpha.Beta",
                    condition: "os(Linux)",
                    file: "Sources/Gamma/Alpha.Beta+Linux.swift"
                )
            )

            var product = Census.Run.Reading.unsound
            product.revisions[1].class = .product

            func standing(_ stated: Census.Repository.Class, _ offender: Census.Package.ID) -> [Census.Finding] {
                stated == .standard
                    ? [.init(rule: .standardDependency, package: offender, detail: "takes \(Census.Laws.package("gamma").underlying) (composition)")]
                    : []
            }
            let libraries = Census.Repository.Class.libraries
            let downstream = Census.Repository.Class.downstream
            let unjudged: [Census.Repository.Class] = [.control, .fork, .house, .statute, Census.Repository.Class.none]
            let libraryRules: [Census.Rule] = [
                .packageCycle, .duplicatePath, .kindPackage, .gluePackage, .unreadManifest,
            ]
            return [
                .init(
                    "a dependency on a repository outside the run is no finding",
                    outside,
                    asking: [.packageCycle],
                    finds: []
                ),
                .init("a path declared twice in one package is no duplicate", twice, asking: [.duplicatePath], finds: []),
                .init(
                    "a dependency on a repository that is no library is no finding",
                    product,
                    asking: [.packageCycle],
                    finds: []
                ),
                .init(
                    "a library that states no class is judged by the class computed of it",
                    fleet(class: nil),
                    finds: judged(Census.Laws.package("omega")),
                    packages: 10
                ),
                .init(
                    "a repository takes the class census's inventory states of it, whatever it was read with",
                    fleet(class: nil),
                    placing: [.init(repository: Census.Laws.slug("omega"), visibility: .public, archived: false, statement: .init(class: .atom))],
                    finds: judged(Census.Laws.package("omega")),
                    ordered: false
                ),
            ]
                + libraries.map { stated in
                    .init(
                        "a library is judged by the class it states, in any organization: \(stated)",
                        fleet(with: "invented", class: stated),
                        finds: judged("invented/omega") + standing(stated, "invented/omega"),
                        ordered: false
                    )
                }
                + unjudged.map { stated in
                    .init(
                        "a repository of another class is stored and not judged: \(stated)",
                        fleet(class: stated),
                        finds: [],
                        packages: 10
                    )
                }
                + downstream.map { stated in
                    .init(
                        "a downstream repository is not judged by library rules: \(stated)",
                        fleet(class: stated),
                        asking: libraryRules,
                        finds: [],
                        packages: 10
                    )
                }
                + downstream.map { stated in
                    .init(
                        "a downstream repository shadowing a library path is judged by duplicate downstream: \(stated)",
                        fleet(class: stated),
                        asking: [.duplicateDownstream],
                        finds: [
                            .init(
                                rule: .duplicateDownstream,
                                package: Census.Laws.package("omega"),
                                detail: "Alpha.Beta (declared in \(Census.Laws.package("alpha-beta")))"
                            )
                        ],
                        packages: 10
                    )
                }
        }

        static var layering: [Self] {
            func held(_ words: String, _ layer: Census.Repository.Layer?) -> Census.Placement {
                .init(repository: Census.Laws.slug(words), visibility: .public, archived: false, statement: .init(class: .standard, layer: layer))
            }
            let reading = fleet([
                invented(.standard, "standard"),
                invented(.composition, "retry", takes: [Census.Laws.slug("standard")]),
                invented(.standard, "system", takes: [Census.Laws.slug("standard"), Census.Laws.slug("retry"), Census.Laws.slug("upper")]),
                invented(.composition, "joined", takes: [Census.Laws.slug("system"), Census.Laws.slug("retry")]),
                invented(.composition, "kernel", takes: [Census.Laws.slug("joined"), Census.Laws.slug("standard")]),
                invented(.composition, "upper"),
                invented(.atom, "other", takes: [Census.Laws.slug("kernel")]),
            ])
            let placements = [
                held("standard", .standard), held("retry", .retry), held("system", .system), held("joined", .joined),
                held("kernel", .kernel), held("upper", .kernel), held("other", nil),
            ]
            return [
                .init(
                    """
                    a platform package that takes a platform package of a higher layer, or the retry layer beside one \
                    system, is found; one that takes a lower layer is not, and a package that is no platform package is \
                    not judged
                    """,
                    reading,
                    placing: placements,
                    asking: [.platformLayer],
                    finds: [
                        .init(rule: .platformLayer, package: Census.Laws.package("system"), detail: "stack/upper: system takes kernel"),
                        .init(rule: .platformLayer, package: Census.Laws.package("system"), detail: "stack/retry: system takes retry"),
                    ]
                ),
                .init(
                    "a package with no stated layer is not judged",
                    reading,
                    placing: placements.map { $0.repository == Census.Laws.slug("system") ? held("system", nil) : $0 },
                    asking: [.platformLayer],
                    finds: []
                ),
            ]
        }

        static var lowering: [Self] {
            let kernel = invented(.atom, "kernel", types: ["Kernel", "Kernel.Event"])
            let io = invented(.composition, "io", takes: [Census.Laws.slug("kernel")], types: ["IO", "Kernel.Event.Actor", "Kernel.Event.Actor.State"])
            let thread = invented(.composition, "thread", takes: [Census.Laws.slug("kernel")])
            let held = invented(
                .composition,
                "io",
                takes: [Census.Laws.slug("kernel"), Census.Laws.slug("thread")],
                types: ["IO", "Kernel.Event.Actor"]
            )
            let apart = invented(.composition, "io", types: ["IO", "Kernel.Event.Actor"])
            let claimed = invented(.standard, "kernel-event-actor", takes: [Census.Laws.slug("kernel")], types: ["Kernel.Event.Actor"])
            let publisher = invented(.standard, "iso", types: ["ISO"])
            let publication = invented(.standard, "iso-80000-1", takes: [Census.Laws.slug("iso")], types: ["ISO.80000", "ISO.80000.1"])
            var aliased = invented(.composition, "io", takes: [Census.Laws.slug("kernel")])
            aliased.declarations.append(
                .init(
                    package: Census.Laws.package("io"),
                    target: "Io",
                    path: "Kernel.Event.Content",
                    kind: .typealias,
                    file: "Sources/Io/Kernel.Event.Content.swift"
                )
            )
            let binary = invented(.atom, "binary", types: ["Binary"])
            let formatter = invented(.composition, "formatter", takes: [Census.Laws.slug("binary")], types: ["Formatter", "Binary.Formatter"])
            return [
                .init(
                    """
                    a type declared in the namespace of a lower package that could hold it is found once, at its outermost \
                    path, with the package that owns the namespace
                    """,
                    fleet([kernel, io]),
                    asking: [.lowerNamespace],
                    finds: [
                        .init(
                            rule: .lowerNamespace,
                            package: Census.Laws.package("io"),
                            detail: "Kernel.Event.Actor belongs in \(Census.Laws.package("kernel").underlying)"
                        )
                    ]
                ),
                .init(
                    "a type the lower package cannot hold, because another dependency of the package reaches it, is no finding",
                    fleet([kernel, thread, held]),
                    asking: [.lowerNamespace],
                    finds: []
                ),
                .init(
                    "a type at the path the package's name claims is no finding",
                    fleet([kernel, claimed]),
                    asking: [.lowerNamespace],
                    finds: []
                ),
                .init(
                    "a publication in its publisher's namespace, named under the publisher, is no finding",
                    fleet([publisher, publication]),
                    asking: [.lowerNamespace],
                    finds: []
                ),
                .init(
                    "a capability named for its package at the end of the chain is no finding",
                    fleet([binary, formatter]),
                    asking: [.lowerNamespace],
                    finds: []
                ),
                .init(
                    "a typealias in the namespace of a lower package is no finding",
                    fleet([kernel, aliased]),
                    asking: [.lowerNamespace],
                    finds: []
                ),
                .init(
                    "a namespace of a package the package does not take is no finding",
                    fleet([kernel, apart]),
                    asking: [.lowerNamespace],
                    finds: []
                ),
            ]
        }

        static var bodies: [Self] {
            let kernel = invented(.standard, "kernel", types: ["Kernel", "Kernel.Clock"])
            let thread = invented(.standard, "thread", takes: [Census.Laws.slug("kernel")], types: ["Thread"])
            func top(_ class: Census.Repository.Class, _ words: String) -> Census.Run.Reading {
                var facts = invented(`class`, words, takes: [Census.Laws.slug("kernel"), Census.Laws.slug("thread")], types: ["Orchard"])
                let package = Census.Laws.package(words)
                func member(_ name: String, in target: Package::Package.Target.Name = "Orchard", logic: Bool = true) -> Census.Member {
                    .init(package: package, target: target, owner: "Orchard", name: name, isStatic: true, hasLogic: logic, file: "Sources/Orchard/Orchard.swift")
                }
                facts.members += [
                    member("general()"), member("own()"), member("failing()"), member("plain()"), member("sugar()", logic: false),
                    member("tested()", in: "Orchard Tests"),
                    .init(package: package, target: "Orchard", owner: "Orchard.Columns", name: "instance()", hasLogic: true, file: "Sources/Orchard/Orchard.swift"),
                    .init(
                        package: package,
                        target: "Orchard",
                        owner: "Kernel.Clock",
                        isInExtension: true,
                        name: "bound()",
                        hasLogic: true,
                        file: "Sources/Orchard/Kernel.Clock.swift",
                        line: 2
                    ),
                ]
                facts.members += [
                    .init(
                        package: package,
                        target: "Orchard",
                        owner: "Orchard",
                        isInExtension: true,
                        name: "witness()",
                        isStatic: true,
                        hasLogic: true,
                        file: "Sources/Orchard/Orchard+Ticking.swift",
                        line: 2
                    ),
                    member("\(words)Release"),
                    member("flagged()"), member("twice()"), member("annotated()"), member("listed()"),
                    .init(
                        package: package,
                        target: "Orchard",
                        owner: "Orchard",
                        kind: .let,
                        name: "options",
                        isStatic: true,
                        result: "Set<String>",
                        isStored: true,
                        file: "Sources/Orchard/Orchard.swift"
                    ),
                    .init(
                        package: package,
                        target: "Orchard",
                        owner: "Orchard",
                        name: "stated()",
                        isStatic: true,
                        hasLogic: true,
                        isWrittenOut: true,
                        file: "Sources/Orchard/Orchard.swift"
                    ),
                    .init(
                        package: package,
                        target: "Orchard",
                        owner: "Orchard",
                        kind: .let,
                        name: "flags",
                        isStatic: true,
                        isStored: true,
                        isLiteral: true,
                        file: "Sources/Orchard/Orchard.swift"
                    ),
                    .init(
                        package: package,
                        target: "Orchard",
                        owner: "Orchard",
                        kind: .let,
                        name: "clock",
                        isStatic: true,
                        result: "Kernel.Clock",
                        isStored: true,
                        file: "Sources/Orchard/Orchard.swift"
                    ),
                ]
                facts.calls += [("flagged()", "flags"), ("twice()", "flags"), ("annotated()", "clock"), ("listed()", "options")].map { body, read in
                    .init(package: package, target: "Orchard", from: "Orchard", member: body, name: read, file: "Sources/Orchard/Orchard.swift")
                }
                facts.extensions += [
                    .init(package: package, target: "Orchard", extended: "Kernel.Clock", requirements: "Tick == Orchard", file: "Sources/Orchard/Kernel.Clock.swift"),
                    .init(package: package, target: "Orchard", extended: "Orchard", conformances: ["Kernel.Ticking"], file: "Sources/Orchard/Orchard+Ticking.swift"),
                ]
                func named(
                    _ name: String,
                    in target: Package::Package.Target.Name = "Orchard",
                    _ type: Census.Declaration.Path,
                    of declaring: String,
                    at position: Census.Reference.Position = .body
                ) -> Census.Reference.Resolved {
                    let held = Census.Laws.package(declaring)
                    let declared = Package::Package.Target.Name(declaring.prefix(1).uppercased() + declaring.dropFirst())
                    return .init(
                        package: package,
                        target: target,
                        from: "Orchard",
                        member: name,
                        position: position,
                        type: type,
                        declaring: .init(package: held, target: declared)
                    )
                }
                let resolved: [Census.Reference.Resolved] = [
                    named("general()", "Kernel.Clock", of: "kernel"), named("general()", "Thread", of: "thread"),
                    named("own()", "Kernel", of: "kernel"), named("own()", "Orchard", of: words),
                    named("failing()", "Kernel", of: "kernel"), named("failing()", "Orchard", of: words, at: .thrown),
                    named("instance()", "Kernel", of: "kernel"), named("witness()", "Kernel", of: "kernel"),
                    named("\(words)Release", "Kernel", of: "kernel"),
                    named("stated()", "Kernel", of: "kernel"),
                    named("flagged()", "Kernel", of: "kernel"), named("flagged()", "Orchard", of: words),
                    named("twice()", "Orchard", of: words), named("twice()", "Orchard", of: words, at: .parameter),
                    named("annotated()", "Orchard", of: words), named("listed()", "Orchard", of: words),
                    named("sugar()", "Kernel", of: "kernel"), named("tested()", in: "Orchard Tests", "Kernel", of: "kernel"),
                    .init(
                        package: Census.Laws.package("thread"),
                        target: "Thread",
                        from: "Thread",
                        member: "run()",
                        type: "Kernel",
                        declaring: .init(package: Census.Laws.package("kernel"), target: "Kernel")
                    ),
                ]
                return .init(judging: .init(name: "invented", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [kernel, thread, facts], resolved: resolved))
            }
            let orchard = Census.Laws.package("orchard")
            return [
                .init(
                    """
                    a body with logic in a product that names no type of its repository is found, with the highest package \
                    it names, also when it throws an error type of its own; one that names its own type, an instance member \
                    of its own type or of a type nested in it, one in an extension bound to its own type or making it conform, one named for its \
                    repository, one without logic and one in a test target are not; a name of its own type that only reads a constant
                    of a lower or standard type does not count, and a body that only writes a value out with words is none
                    """,
                    top(.product, "orchard"),
                    asking: [.generalBody],
                    finds: [
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.general() names at most \(Census.Laws.package("thread").underlying)"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.failing() names at most \(Census.Laws.package("kernel").underlying)"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.plain() names no type of a package"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.flagged() names at most \(Census.Laws.package("kernel").underlying)"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.annotated() names no type of a package"),
                    ]
                ),
                .init(
                    "a top revision read without a class is judged by the class census places its repository in",
                    unclassed(top(.product, "orchard")),
                    placing: [.init(repository: Census.Laws.slug("orchard"), visibility: .public, archived: false, statement: .init(class: .product))],
                    asking: [.generalBody],
                    finds: [
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.general() names at most \(Census.Laws.package("thread").underlying)"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.failing() names at most \(Census.Laws.package("kernel").underlying)"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.plain() names no type of a package"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.flagged() names at most \(Census.Laws.package("kernel").underlying)"),
                        .init(rule: .generalBody, package: orchard, detail: "Orchard: Orchard.annotated() names no type of a package"),
                    ]
                ),
                .init(
                    "a body with logic in a library that names no type of its repository is no finding",
                    top(.standard, "orchard"),
                    asking: [.generalBody],
                    finds: []
                ),
            ]
        }

        static func plum(_ class: Census.Repository.Class) -> Census.Run.Reading {
            let types: [Census.Declaration.Path] = ["Plum", "Plum.Pit", "Plum.Skin", "Plum.Stem"]
            var facts = invented(`class`, "plum", takes: [Census.Laws.slug("kernel")], types: types)
            facts.declarations.append(
                .init(package: Census.Laws.package("plum"), target: "Plum", path: "Plum.Skin.Tone", kind: .typealias, file: "Sources/Plum/Plum.swift")
            )
            facts.declarations.append(
                .init(package: Census.Laws.package("plum"), target: "Plum", path: "Kernel.Plum", kind: .typealias, file: "Sources/Plum/Plum.swift")
            )
            let orchard = invented(.product, "orchard", takes: [Census.Laws.slug("plum")], types: ["Orchard"])
            let package = Census.Laws.package("plum")
            facts.members.removeAll { $0.owner == "Plum" }
            facts.members += [
                .init(package: package, target: "Plum", owner: "Plum.Pit", kind: .var, name: "weight", isStored: true, file: "Sources/Plum/Plum.swift"),
                .init(package: package, target: "Plum", owner: "Plum.Skin", name: "color()", file: "Sources/Plum/Plum.swift"),
                .init(package: package, target: "Plum", owner: [], name: "peel()", file: "Sources/Plum/Plum.swift"),
                .init(package: package, target: "Plum", owner: "Kernel", isInExtension: true, name: "plum()", file: "Sources/Plum/Plum.swift"),
            ]
            func named(_ from: Census.Declaration.Path, _ member: String, _ type: Census.Declaration.Path, in declaring: String) -> Census.Reference.Resolved {
                let held = Census.Laws.package(declaring)
                let target = Package::Package.Target.Name(declaring.prefix(1).uppercased() + declaring.dropFirst())
                return .init(package: package, target: "Plum", from: from, member: member, type: type, declaring: .init(package: held, target: target))
            }
            let resolved: [Census.Reference.Resolved] = [
                named("Plum.Pit", "weight", "Plum.Stem", in: "plum"),
                named("Plum.Pit", "weight", "Stone", in: "quarry"),
                named("Plum.Skin", "color()", "Kernel", in: "kernel"),
                named([], "peel()", "Plum.Skin", in: "plum"),
                named("Kernel", "plum()", "Kernel", in: "kernel"),
                .init(
                    package: Census.Laws.package("orchard"),
                    target: "Orchard",
                    from: "Orchard",
                    member: "pick()",
                    type: "Plum.Pit",
                    declaring: .init(package: package, target: "Plum")
                ),
            ]
            let kernel = invented(.atom, "kernel", types: ["Kernel"])
            return .init(judging: .init(name: "invented", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [kernel, facts, orchard], resolved: resolved))
        }

        static let plumParts = """
            Plum: 3 parts share no type: Plum.Skin, Plum.Skin.Tone, peel(), used by no target read; Kernel.Plum, extension \
            Kernel, used by no target read; Plum.Pit, Plum.Stem, used by Orchard
            """

        static var parts: [Self] {
            func called() -> Census.Run.Reading {
                var reading = plum(.atom)
                let package = Census.Laws.package("plum")
                reading.revisions[1].members += [
                    .init(package: package, target: "Plum", owner: "Plum.Pit.Seeds", isInExtension: true, kind: .var, name: "count", file: "Sources/Plum/Plum.swift"),
                    .init(package: package, target: "Plum", owner: [], name: "core()", access: .fileprivate, file: "Sources/Plum/Core.swift"),
                    .init(package: package, target: "Plum", owner: "Thread", isInExtension: true, kind: .`init`, name: "init(_:)", file: "Sources/Plum/Plum.swift"),
                    .init(package: package, target: "Plum", owner: "Seed", isInExtension: true, kind: .`init`, name: "init(count:)", file: "Sources/Plum/Plum.swift"),
                ]
                reading.revisions[1].calls += [
                    .init(package: package, target: "Plum", from: "Plum.Skin", member: "color()", name: "plum()", file: "Sources/Plum/Plum.swift"),
                    .init(package: package, target: "Plum", from: "Plum.Skin", member: "color()", name: "core()", file: "Sources/Plum/Plum.swift"),
                    .init(package: package, target: "Plum", from: "Plum.Pit", member: "weight", name: "init(_:)", file: "Sources/Plum/Plum.swift"),
                    .init(package: package, target: "Plum", from: "Plum.Pit", member: "weight", name: "init(count:)", file: "Sources/Plum/Plum.swift"),
                ]
                return .init(judging: reading)
            }
            let linked = """
                Plum: 4 parts share no type: Kernel.Plum, Plum.Skin, Plum.Skin.Tone, extension Kernel and 1 more, used by no \
                target read; Plum.Pit, Plum.Stem, extension Plum.Pit.Seeds, extension Seed, used by Orchard; core(), no type to trace its users; \
                extension Thread, no type to trace its users
                """
            return [
                .init(
                    """
                    the declarations of an atom's library target that share no type are found as parts, each with the targets \
                    that use it: a namespace, a type from outside the package and nesting link nothing, and a typealias in a type or an extension is its member
                    """,
                    plum(.atom),
                    asking: [.unlinkedParts],
                    finds: [.init(rule: .unlinkedParts, package: Census.Laws.package("plum"), detail: plumParts)]
                ),
                .init(
                    """
                    a member of a free function or of an extension of a type from outside the package that a declaration uses by \
                    name is in that declaration's part, unless it is private to another file or an initializer without a label; an extension of a type that the package \
                    does not declare, nested in one it does, is in that type's part
                    """,
                    called(),
                    asking: [.unlinkedParts],
                    finds: [.init(rule: .unlinkedParts, package: Census.Laws.package("plum"), detail: linked)]
                ),
                .init(
                    "a revision read without a class is judged by the class census places its repository in",
                    unclassed(plum(.atom)),
                    placing: [.init(repository: Census.Laws.slug("plum"), visibility: .public, archived: false, statement: .init(class: .atom))],
                    asking: [.unlinkedParts],
                    finds: [.init(rule: .unlinkedParts, package: Census.Laws.package("plum"), detail: plumParts)]
                ),
                .init(
                    "a small type of the library's own root with its glue to another package's type is no part apart when it needs nothing more",
                    fig(needing: true),
                    asking: [.unlinkedParts],
                    finds: []
                ),
                .init(
                    "a small type with glue that needs a dependency the rest does not need is a part of its own",
                    fig(needing: false),
                    asking: [.unlinkedParts],
                    finds: [
                        .init(
                            rule: .unlinkedParts,
                            package: Census.Laws.package("fig"),
                            detail: "Fig: 2 parts share no type: Fig.Clause, extension Insert, used by no target read; Fig, used by no target read"
                        )
                    ]
                ),
                .init(
                    "glue on another package's type alone is no part apart when the rest takes that package",
                    shim(needing: true),
                    asking: [.unlinkedParts],
                    finds: []
                ),
                .init(
                    "glue on a type of a package the rest does not take is a part of its own",
                    shim(needing: false),
                    asking: [.unlinkedParts],
                    finds: [
                        .init(
                            rule: .unlinkedParts,
                            package: Census.Laws.package("fig"),
                            detail: "Fig: 2 parts share no type: Fig, used by no target read; extension Insert, no type to trace its users"
                        )
                    ]
                ),
                .init(
                    "a standard's target is no finding: its document decides what it holds",
                    plum(.standard),
                    asking: [.unlinkedParts],
                    finds: []
                ),
            ]
        }

        static func fig(needing rows: Bool) -> Census.Run.Reading {
            var facts = invented(.composition, "fig", takes: [Census.Laws.slug("kernel")], types: ["Fig", "Fig.Clause"])
            let package = Census.Laws.package("fig")
            facts.members = [
                .init(package: package, target: "Fig", owner: "Fig", kind: .var, name: "rows", isStored: true, file: "Sources/Fig/Fig.swift"),
                .init(package: package, target: "Fig", owner: "Insert", isInExtension: true, name: "or(_:)", file: "Sources/Fig/Fig.swift"),
            ]
            func named(_ from: Census.Declaration.Path, _ member: String, _ type: Census.Declaration.Path, in declaring: String) -> Census.Reference.Resolved {
                let held = Census.Laws.package(declaring)
                let target = Package::Package.Target.Name(declaring.prefix(1).uppercased() + declaring.dropFirst())
                return .init(package: package, target: "Fig", from: from, member: member, type: type, declaring: .init(package: held, target: target))
            }
            var resolved = [
                named("Insert", "or(_:)", "Fig.Clause", in: "fig"),
                named("Insert", "or(_:)", "Insert", in: "kernel"),
            ]
            if rows { resolved.append(named("Fig", "rows", "Kernel", in: "kernel")) }
            let kernel = invented(.atom, "kernel", types: ["Kernel"])
            return .init(judging: .init(name: "invented", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [kernel, facts], resolved: resolved))
        }

        static func shim(needing rows: Bool) -> Census.Run.Reading {
            var facts = invented(.composition, "fig", takes: [Census.Laws.slug("kernel")], types: ["Fig"])
            let package = Census.Laws.package("fig")
            facts.members = [
                .init(package: package, target: "Fig", owner: "Fig", kind: .var, name: "rows", isStored: true, file: "Sources/Fig/Fig.swift"),
                .init(package: package, target: "Fig", owner: "Insert", isInExtension: true, name: "or(_:)", file: "Sources/Fig/Shim.swift"),
            ]
            let kernel = Census.Reference.Declaring(package: Census.Laws.package("kernel"), target: "Kernel")
            let own = Census.Reference.Declaring(package: package, target: "Fig")
            let resolved = [
                Census.Reference.Resolved(package: package, target: "Fig", position: .extension, type: "Insert", declaring: kernel),
                .init(package: package, target: "Fig", from: "Fig", member: "rows", type: rows ? "Kernel" : "Fig", declaring: rows ? kernel : own),
            ]
            let lower = invented(.atom, "kernel", types: ["Kernel", "Insert"])
            return .init(judging: .init(name: "invented", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [lower, facts], resolved: resolved))
        }

        static func unclassed(_ reading: Census.Run.Reading) -> Census.Run.Reading {
            var unclassed = reading
            for index in unclassed.revisions.indices { unclassed.revisions[index].class = nil }
            return unclassed
        }

        static var copies: [Self] {
            func held(_ words: String, _ bodies: [(String, String)], tested: [(String, String)] = []) -> Census.Revision.Facts {
                let name = words.prefix(1).uppercased() + words.dropFirst()
                var facts = invented(.atom, words, types: [.init([name])])
                let package = Census.Laws.package(words)
                let tests = Package::Package.Target.Name(name + " Tests")
                func member(_ body: (String, String), in target: Package::Package.Target.Name) -> Census.Member {
                    .init(package: package, target: target, owner: .init([name]), name: body.0, hasLogic: true, digest: .init(body.1), file: "Sources/\(name)/\(name).swift")
                }
                facts.members += bodies.map { member($0, in: .init(name)) } + tested.map { member($0, in: tests) }
                return facts
            }
            let plum = held("plum", [("f()", "d1"), ("g()", "d2"), ("i()", "d3"), ("j()", "d3")])
            let pear = held("pear", [("h()", "d1")], tested: [("k()", "d2")])
            let (plums, pears) = (Census.Laws.package("plum"), Census.Laws.package("pear"))
            func written(_ words: String, _ body: String, _ said: [String]) -> Census.Revision.Facts {
                var facts = held(words, [(body, "e1")])
                facts.members = facts.members.map {
                    .init(package: $0.package, target: $0.target, owner: $0.owner, name: $0.name, hasLogic: true, digest: $0.digest, words: said, file: $0.file)
                }
                return facts
            }
            let (fig, lime) = (written("fig", "a()", ["=", "\"Byte\""]), written("lime", "b()", ["=", "\"Tagged\""]))
            let (figs, limes) = (Census.Laws.package("fig"), Census.Laws.package("lime"))
            func shaped(_ package: Census.Package.ID, _ own: String, _ other: String, _ against: String) -> Census.Finding {
                let reason = "differs from the first: " + against
                return .init(
                    rule: .bodyCopy,
                    package: package,
                    detail: "\(own) has the same shape as \(other); \(reason)",
                    remedy: .init(kind: .nothing, named: reason)
                )
            }
            return [
                .init(
                    """
                    a body whose digest two repositories hold is found at each place, naming the others; a copy within one \
                    repository and a copy in a test target are not
                    """,
                    fleet([plum, pear]),
                    asking: [.bodyCopy],
                    finds: [
                        .init(
                            rule: .bodyCopy,
                            package: pears,
                            detail: "Pear: Pear.h() has the same body as \(plums.underlying) Plum: Plum.f()",
                            remedy: .init(kind: .drop, named: "1 of its 1 bodies are copies of \(plums.underlying), and no package takes it")
                        ),
                        .init(
                            rule: .bodyCopy,
                            package: plums,
                            detail: "Plum: Plum.f() has the same body as \(pears.underlying) Pear: Pear.h()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                    ],
                    ordered: false
                ),
                .init(
                    "bodies of one shape that write another text are no copy: each is found apart, naming what differs, and nothing is called",
                    fleet([fig, lime]),
                    asking: [.bodyCopy],
                    finds: [
                        shaped(figs, "Fig: Fig.a()", "\(limes.underlying) Lime: Lime.b()", "\"Byte\" against \"Tagged\""),
                        shaped(limes, "Lime: Lime.b()", "\(figs.underlying) Fig: Fig.a()", "\"Tagged\" against \"Byte\""),
                    ],
                    ordered: false
                ),
            ]
        }

        static var passages: [Self] {
            func held(
                _ words: String,
                takes: [GitHub.API.Repository.Slug] = [],
                _ bodies: [(String, Census.Passage.Kind, Census.Passage.Digest)]
            ) -> Census.Revision.Facts {
                let name = words.prefix(1).uppercased() + words.dropFirst()
                var facts = invented(.atom, words, takes: takes, types: [.init([name])])
                facts.passages = bodies.map { member, kind, digest in
                    .init(package: Census.Laws.package(words), target: .init(name), declaration: "\(name).\(member)", kind: kind, digest: digest)
                }
                return facts
            }
            let kernel = held("kernel", [("a()", .statements, "d4"), ("b()", .statements, "d5")])
            let pear = held("pear", takes: [Census.Laws.slug("kernel")], [("h()", .statements, "d1"), ("n()", .number, "cbf29ce4")])
            let plum = held(
                "plum",
                takes: [Census.Laws.slug("pear")],
                [
                    ("f()", .statements, "d2"), ("g()", .statements, "d2"), ("g()", .statements, "d3"), ("i()", .statements, "d3"),
                    ("j()", .statements, "d4"), ("k()", .statements, "d6"), ("m()", .number, "cbf29ce4"), ("m()", .number, "9e3779b9"),
                ]
            )
            let fig = held("fig", [("l()", .statements, "d1"), ("l()", .statements, "d6"), ("o()", .statements, "9e3779b9")])
            let (kernels, pears) = (Census.Laws.package("kernel"), Census.Laws.package("pear"))
            let (plums, figs) = (Census.Laws.package("plum"), Census.Laws.package("fig"))
            let fleet = fleet([kernel, pear, plum, fig])
            return [
                .init(
                    "a body that holds a run of statements of another body of its repository is found, naming every such body once",
                    fleet,
                    asking: [.repeatedPassage],
                    finds: [
                        .init(
                            rule: .repeatedPassage,
                            package: plums,
                            detail: "Plum: Plum.f() repeats statements of \(plums.underlying) Plum: Plum.g()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                        .init(
                            rule: .repeatedPassage,
                            package: plums,
                            detail: "Plum: Plum.g() repeats statements of \(plums.underlying) Plum: Plum.f(), \(plums.underlying) Plum: Plum.i()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                        .init(
                            rule: .repeatedPassage,
                            package: plums,
                            detail: "Plum: Plum.i() repeats statements of \(plums.underlying) Plum: Plum.g()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                    ]
                ),
                .init(
                    "a body that holds statements of a body in a repository neither takes is found at both; a number that reads like a digest is none",
                    fleet,
                    asking: [.sharedPassage],
                    finds: [
                        .init(
                            rule: .sharedPassage,
                            package: figs,
                            detail: "Fig: Fig.l() shares statements with \(pears.underlying) Pear: Pear.h(), \(plums.underlying) Plum: Plum.k()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                        .init(
                            rule: .sharedPassage,
                            package: pears,
                            detail: "Pear: Pear.h() shares statements with \(figs.underlying) Fig: Fig.l()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                        .init(
                            rule: .sharedPassage,
                            package: plums,
                            detail: "Plum: Plum.k() shares statements with \(figs.underlying) Fig: Fig.l()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                    ]
                ),
                .init(
                    "a body that holds statements of a package it takes, also through another, is found alone: the lower one is not",
                    fleet,
                    asking: [.lowerPassage],
                    finds: [
                        .init(
                            rule: .lowerPassage,
                            package: plums,
                            detail: "Plum: Plum.j() has statements a package it takes has: \(kernels.underlying) Kernel: Kernel.a()",
                            remedy: .init(kind: .open, named: "\(kernels.underlying) Kernel: Kernel.a()")
                        )
                    ]
                ),
                .init(
                    "a number that two repositories write is found at both, whichever takes the other",
                    fleet,
                    asking: [.sharedNumber],
                    finds: [
                        .init(
                            rule: .sharedNumber,
                            package: pears,
                            detail: "Pear: Pear.n() writes the number 0xcbf29ce4, as does \(plums.underlying) Plum: Plum.m()",
                            remedy: .init(kind: .nothing, named: "no copy is in a package this one takes")
                        ),
                        .init(
                            rule: .sharedNumber,
                            package: plums,
                            detail: "Plum: Plum.m() writes the number 0xcbf29ce4, as does \(pears.underlying) Pear: Pear.n()",
                            remedy: .init(kind: .open, named: "\(pears.underlying) Pear: Pear.n()")
                        ),
                    ]
                ),
            ]
        }

        static var remedies: [Self] {
            func title(_ words: String) -> String { words.prefix(1).uppercased() + words.dropFirst() }
            func held(
                _ words: String,
                takes: [GitHub.API.Repository.Slug] = [],
                conforming: [String] = [],
                access: Census.Access = .public,
                condition: String = "",
                synthesizable: Bool? = nil,
                _ bodies: [(member: String, digest: String)]
            ) -> Census.Revision.Facts {
                var facts = invented(.atom, words, takes: takes, types: [.init([title(words)])])
                let package = Census.Laws.package(words)
                facts.members += bodies.map { member, digest in
                    .init(
                        package: package,
                        target: .init(title(words)),
                        owner: .init([title(words)]),
                        name: member,
                        access: access,
                        hasLogic: true,
                        digest: .init(digest),
                        condition: condition,
                        file: "Sources/A.swift",
                        isSynthesizable: synthesizable
                    )
                }
                if !conforming.isEmpty {
                    facts.extensions.append(
                        .init(package: package, target: .init(title(words)), extended: .init([title(words)]), conformances: conforming, file: "Sources/A.swift")
                    )
                }
                return facts
            }
            func place(_ words: String, _ member: String) -> String {
                "\(Census.Laws.package(words).underlying) \(title(words)): \(title(words)).\(member)"
            }
            func found(
                _ words: String,
                _ member: String,
                as other: (words: String, member: String),
                _ kind: Census.Finding.Remedy.Kind,
                _ named: String
            ) -> Census.Finding {
                .init(
                    rule: .bodyCopy,
                    package: Census.Laws.package(words),
                    detail: "\(title(words)): \(title(words)).\(member) has the same body as \(place(other.words, other.member))",
                    remedy: .init(kind: kind, named: named)
                )
            }
            let apart = "no copy is in a package this one takes"
            let requirement = "a protocol requires the member of its own type"
            let platforms = "no two of the copies are compiled for one platform"
            let unread = "whether the compiler would write it is not known"
            let medlar = [Census.Laws.slug("medlar")]
            let own = [(member: "h()", digest: "c1"), (member: "u()", digest: "c2"), (member: "v()", digest: "c3")]
            let lower = held("medlar", [("f()", "c1")])
            func equality(_ law: String, synthesizable: Bool?, _ kind: Census.Finding.Remedy.Kind, _ named: String) -> Self {
                let member = "==(_:_:)"
                func compared(_ words: String) -> Census.Revision.Facts {
                    held(words, conforming: ["Equatable"], synthesizable: synthesizable, [(member, "c1")])
                }
                return .init(
                    law,
                    fleet([compared("medlar"), compared("quince")]),
                    asking: [.bodyCopy],
                    finds: [
                        found("medlar", member, as: ("quince", member), kind, named),
                        found("quince", member, as: ("medlar", member), kind, named),
                    ],
                    ordered: false
                )
            }
            func foreign(_ words: String) -> Census.Revision.Facts {
                var facts = held(words, [])
                let package = Census.Laws.package(words)
                facts.members.append(
                    .init(
                        package: package,
                        target: .init(title(words)),
                        owner: .init(["Swift", "Duration"]),
                        isInExtension: true,
                        name: "description",
                        hasLogic: true,
                        digest: "c1",
                        file: "Sources/A.swift"
                    )
                )
                facts.extensions.append(
                    .init(
                        package: package,
                        target: .init(title(words)),
                        extended: .init(["Swift", "Duration"]),
                        conformances: ["CustomStringConvertible"],
                        file: "Sources/A.swift"
                    )
                )
                return facts
            }
            func foreignCopy(_ words: String, of other: String) -> Census.Finding {
                let against = "\(Census.Laws.package(other).underlying) \(title(other)): Swift.Duration.description"
                return .init(
                    rule: .bodyCopy,
                    package: Census.Laws.package(words),
                    detail: "\(title(words)): Swift.Duration.description has the same body as \(against)",
                    remedy: .init(kind: .nothing, named: apart)
                )
            }
            func pair(
                _ law: String,
                _ below: Census.Revision.Facts,
                _ upper: Census.Revision.Facts,
                _ kind: Census.Finding.Remedy.Kind,
                _ named: String,
                besides: [Census.Revision.Facts] = [],
                lower: String? = nil
            ) -> Self {
                .init(
                    law,
                    fleet([below, upper] + besides),
                    asking: [.bodyCopy],
                    finds: [
                        found("medlar", "f()", as: ("quince", "h()"), .nothing, lower ?? apart),
                        found("quince", "h()", as: ("medlar", "f()"), kind, named),
                    ],
                    ordered: false
                )
            }
            let dropped = "1 of its 1 bodies are copies of \(Census.Laws.package("medlar").underlying), and no package takes it"
            return [
                pair(
                    "a copy of a public body of a package it takes is a call of that body",
                    lower,
                    held("quince", takes: medlar, own),
                    .call,
                    place("medlar", "f()")
                ),
                pair(
                    "a copy of a body the package cannot see has it opened first",
                    held("medlar", access: .internal, [("f()", "c1")]),
                    held("quince", takes: medlar, own),
                    .open,
                    place("medlar", "f()")
                ),
                .init(
                    "copies compiled for platforms that exclude each other are set apart at both places, also where neither takes the other",
                    fleet([held("medlar", condition: "os(Windows)", [("f()", "c1")]), held("quince", condition: "os(macOS)", [("h()", "c1")])]),
                    asking: [.bodyCopy],
                    finds: [
                        found("medlar", "f()", as: ("quince", "h()"), .nothing, platforms),
                        found("quince", "h()", as: ("medlar", "f()"), .nothing, platforms),
                    ],
                    ordered: false
                ),
                .init(
                    "the same copies compiled for one platform in common stay findings",
                    fleet([held("medlar", condition: "os(Linux)", [("f()", "c1")]), held("quince", condition: "!os(Windows)", [("h()", "c1")])]),
                    asking: [.bodyCopy],
                    finds: [
                        found("medlar", "f()", as: ("quince", "h()"), .nothing, apart),
                        found("quince", "h()", as: ("medlar", "f()"), .nothing, apart),
                    ],
                    ordered: false
                ),
                equality(
                    "an == the compiler would write is deleted and the conformance declared, also between packages that take neither",
                    synthesizable: true,
                    .declare,
                    "the compiler writes this body"
                ),
                equality("an == the compiler would not write is no finding a repair can end", synthesizable: false, .nothing, requirement),
                equality("an == of which it is not known whether the compiler would write it stays a finding", synthesizable: nil, .nothing, unread),
                .init(
                    "a member a protocol requires of a type of each package is set apart at both places, also where neither takes the other",
                    fleet([
                        held("medlar", conforming: ["CustomStringConvertible"], [("description", "c1")]),
                        held("quince", conforming: ["CustomStringConvertible"], [("description", "c1")]),
                    ]),
                    asking: [.bodyCopy],
                    finds: [
                        found("medlar", "description", as: ("quince", "description"), .nothing, requirement),
                        found("quince", "description", as: ("medlar", "description"), .nothing, requirement),
                    ],
                    ordered: false
                ),
                .init(
                    "a member of a type from outside the package stays a finding, though a protocol requires it",
                    fleet([foreign("medlar"), foreign("quince")]),
                    asking: [.bodyCopy],
                    finds: [foreignCopy("medlar", of: "quince"), foreignCopy("quince", of: "medlar")],
                    ordered: false
                ),
                pair(
                    "copies compiled for different platforms give no action",
                    held("medlar", condition: "os(Windows)", [("f()", "c1")]),
                    held("quince", takes: medlar, condition: "!os(Windows)", own),
                    .nothing,
                    platforms,
                    lower: platforms
                ),
                pair(
                    "a package nine in ten of whose bodies are one other's, which no package takes, is dropped whole",
                    lower,
                    held("quince", takes: medlar, [("h()", "c1")]),
                    .drop,
                    dropped
                ),
                pair(
                    "the same package is not dropped where a package takes it",
                    lower,
                    held("quince", takes: medlar, [("h()", "c1")]),
                    .call,
                    place("medlar", "f()"),
                    besides: [held("guava", takes: [Census.Laws.slug("quince")], [("w()", "c9")])]
                ),
                .init(
                    "a member a protocol requires gives no action, and the copy that no protocol asks for stays",
                    fleet([
                        held("medlar", [("description", "c1")]),
                        held(
                            "quince",
                            takes: medlar,
                            conforming: ["Swift.CustomStringConvertible"],
                            [("description", "c1"), ("u()", "c2"), ("v()", "c3")]
                        ),
                    ]),
                    asking: [.bodyCopy],
                    finds: [
                        found("medlar", "description", as: ("quince", "description"), .nothing, apart),
                        found("quince", "description", as: ("medlar", "description"), .nothing, requirement),
                    ],
                    ordered: false
                ),
            ]
        }

        static var privacy: [Self] {
            func held(_ repository: GitHub.API.Repository.Slug, _ visibility: GitHub.API.Repository.Visibility) -> Census.Placement {
                .init(repository: repository, visibility: visibility, archived: false, statement: .init(class: .atom))
            }
            func held(_ words: String, _ visibility: GitHub.API.Repository.Visibility) -> Census.Placement {
                held(Census.Laws.slug(words), visibility)
            }
            let secret = GitHub.API.Repository.Slug(owner: Census.Laws.organization, name: "Secret")
            let nu = invented(.atom, "nu", takes: [secret])
            var tested = invented(.atom, "xi")
            tested.dependencies.append(
                .init(package: Census.Laws.package("xi"), identity: "secret", location: "https://github.com/stack/secret.git")
            )
            tested.requirements.append(.init(package: Census.Laws.package("xi"), target: "Xi Tests", name: "Secret", provider: "secret"))
            let product = Census.Revision.Facts.invented(
                organization: "invented",
                name: "pi",
                class: .product,
                dependencies: [secret],
                products: ["Pi"],
                targets: ["Pi"],
                types: []
            )
            let reading = fleet([nu, tested, product, invented(.atom, "omicron", takes: [Census.Laws.slug("nu")])])
            let placements = [
                held("nu", .public), held("xi", .public), held("omicron", .public), held(secret, .private),
                .init(repository: .init(owner: "invented", name: "pi"), visibility: .public, archived: false, statement: .init(class: .product)),
            ]
            return [
                .init(
                    """
                    a public package that names a private repository is found, also when only its tests take it and in a \
                    repository of any class, and a repository is named as GitHub compares names; one that names a public \
                    repository is not
                    """,
                    reading,
                    placing: placements,
                    asking: [.privateDependency],
                    finds: [
                        .init(rule: .privateDependency, package: "invented/pi", detail: "stack/secret"),
                        .init(rule: .privateDependency, package: Census.Laws.package("nu"), detail: "stack/secret"),
                        .init(rule: .privateDependency, package: Census.Laws.package("xi"), detail: "stack/secret"),
                    ]
                ),
                .init(
                    "an internal repository is no public one either",
                    reading,
                    placing: placements.filter { $0.repository != secret } + [held(secret, .internal)],
                    asking: [.privateDependency],
                    finds: [
                        .init(rule: .privateDependency, package: "invented/pi", detail: "stack/secret"),
                        .init(rule: .privateDependency, package: Census.Laws.package("nu"), detail: "stack/secret"),
                        .init(rule: .privateDependency, package: Census.Laws.package("xi"), detail: "stack/secret"),
                    ]
                ),
                .init(
                    "a private package may name a private repository, and one census place did not list is not asked",
                    reading,
                    placing: [held("nu", .private), held(secret, .private)],
                    asking: [.privateDependency],
                    finds: []
                ),
                .init(
                    "a run without placements finds no private dependency",
                    reading,
                    asking: [.privateDependency],
                    finds: []
                ),
            ]
        }

        static var nesting: [Self] {
            let nested: Census.Package.ID = .init("\(Census.Laws.package("alpha"))/Benchmarks")
            let fixtures: [Census.Package.ID] = [
                .init("\(Census.Laws.package("alpha"))/Tests/Fixtures/Nested"), .init("\(Census.Laws.package("alpha"))/Tests"),
                .init("\(Census.Laws.package("alpha"))/Examples/Tests/Nested"),
            ]
            let placements: [Census.Placement] = [
                .init(repository: Census.Laws.slug("alpha"), visibility: .public, archived: false, statement: .init(class: .atom)),
                .init(repository: Census.Laws.slug("gamma"), visibility: .private, archived: false, statement: .init(class: .composition)),
            ]
            return [
                .init(
                    "a nested package is judged for what it depends on, by no naming rule, and makes no package cycle",
                    fleet(nesting: nested),
                    placing: placements,
                    finds: [.init(rule: .privateDependency, package: nested, detail: Census.Laws.package("gamma").underlying)]
                )
            ]
                + fixtures.map { path in
                    .init("a test fixture is never judged: \(path.underlying)", fleet(nesting: path), placing: placements, finds: [])
                }
        }

        static var shapes: [Self] {
            var specification = Census.Run.Reading.sound
            specification.revisions += [
                Census.Laws.library(
                    .standard,
                    "sigma",
                    products: ["Sigma", "Sigma Grid", "Sigma Dublin Core"],
                    targets: ["Sigma", "Sigma Grid", "Sigma Dublin Core"],
                    types: ["Sigma"]
                ),
                Census.Laws.library(
                    .standard,
                    "sigma-tau",
                    dependencies: [Census.Laws.slug("sigma")],
                    products: ["Sigma Tau"],
                    targets: ["Sigma Tau"],
                    types: ["Sigma.Tau"]
                ),
            ]
            var hoisted = Census.Run.Reading.sound
            var nu = Census.Laws.library(
                .atom,
                "alpha-nu",
                dependencies: [Census.Laws.slug("alpha")],
                products: ["Alpha Nu"],
                targets: ["Alpha Nu"],
                types: ["__AlphaNu"]
            )
            nu.declarations.append(
                .init(
                    package: Census.Laws.package("alpha-nu"),
                    target: "Alpha Nu",
                    path: "Alpha.Nu",
                    kind: .typealias,
                    aliased: "__AlphaNu",
                    file: "Sources/Alpha Nu/Alpha.Nu.swift"
                )
            )
            hoisted.revisions.append(nu)
            let folding = Census.Kind(package: Census.Laws.package("alpha-nu"), parent: Census.Laws.package("alpha"), standing: .fold, round: 1)
            return [
                .init(
                    "a type declared beside its namespace and named into it by a typealias is a kind at the path the typealias names",
                    hoisted,
                    finds: [.init(rule: .kindPackage, package: folding.package, detail: folding.parent.underlying)],
                    kinds: Census.Run.Reading.Sound.kinds + [folding]
                ),
                .init(
                    "a kind is a package of its own when its parent cannot take its dependencies: one reaches the parent, or the parent is an atom and one is not",
                    .sound,
                    asking: [.kindPackage],
                    finds: [],
                    kinds: Census.Run.Reading.Sound.kinds
                ),
                .init(
                    "a kind that could be a part of its parent is found, and one that could not is only listed",
                    .unsound,
                    asking: [.kindPackage],
                    finds: Census.Run.Reading.Unsound.findings.filter { $0.rule == .kindPackage },
                    kinds: Census.Run.Reading.Unsound.kinds
                ),
                .init(
                    "a specification is no kind of another",
                    specification,
                    finds: [],
                    kinds: Census.Run.Reading.Sound.kinds
                ),
            ]
        }

        static var edges: [Self] {
            let up = invented(.atom, "nu", takes: [Census.Laws.slug("omicron")])
            let level = invented(.atom, "pi", takes: [Census.Laws.slug("xi")])
            var tested = invented(.atom, "rho", targets: ["Rho", "Rho Test Support"])
            tested.dependencies.append(
                .init(package: Census.Laws.package("rho"), identity: .init(Census.Laws.identity("sigma")), location: "https://github.com/\(Census.Laws.slug("sigma")).git")
            )
            tested.requirements += [
                .init(package: Census.Laws.package("rho"), target: "Rho Tests", name: "Sigma", provider: .init(Census.Laws.identity("sigma"))),
                .init(package: Census.Laws.package("rho"), target: "Rho Test Support", name: "Sigma", provider: .init(Census.Laws.identity("sigma"))),
            ]
            var gated = invented(.atom, "tau", takes: [Census.Laws.slug("upsilon")])
            gated.gate(.init(Census.Laws.identity("upsilon")))
            let cycle = fleet(
                [
                    up, level, tested, gated,
                    invented(.standard, "omicron"),
                    invented(.atom, "xi"),
                    invented(.composition, "sigma", takes: [Census.Laws.slug("rho")]),
                    invented(.composition, "upsilon", takes: [Census.Laws.slug("tau")]),
                    invented(.atom, "phi", takes: [Census.Laws.slug("chi")]),
                    invented(.atom, "chi", takes: [Census.Laws.slug("phi")]),
                ]
            )
            return [
                .init(
                    "an edge a test target or a Test Support target takes makes a cycle, and a gated edge as any other",
                    cycle,
                    asking: [.packageCycle],
                    finds: [
                        .init(
                            rule: .packageCycle,
                            package: Census.Laws.package("chi"),
                            detail: Census.Laws.cycle("chi", ("phi", ("Chi", "phi", nil)), ("chi", ("Phi", "chi", nil)))
                        ),
                        .init(
                            rule: .packageCycle,
                            package: Census.Laws.package("rho"),
                            detail: Census.Laws.cycle("rho", ("sigma", ("Rho Test Support", "Sigma", nil)), ("rho", ("Sigma", "rho", nil)))
                        ),
                        .init(
                            rule: .packageCycle,
                            package: Census.Laws.package("tau"),
                            detail: Census.Laws.cycle("tau", ("upsilon", ("Tau", "upsilon", "upsilon")), ("tau", ("Upsilon", "tau", nil)))
                        ),
                    ]
                )
            ]
        }

        static var peerGlue: [Self] {
            var testing = invented(.atom, "kappa", targets: ["Kappa", "Kappa Test Support"])
            testing.dependencies.append(
                .init(package: Census.Laws.package("kappa"), identity: .init(Census.Laws.identity("iota")), location: "https://github.com/\(Census.Laws.slug("iota")).git")
            )
            testing.requirements.append(
                .init(package: Census.Laws.package("kappa"), target: "Kappa Test Support", name: "Iota", provider: .init(Census.Laws.identity("iota")))
            )
            let fleet = fleet(
                [
                    invented(.atom, "iota", takes: [Census.Laws.slug("theta")]),
                    invented(.atom, "theta", takes: [Census.Laws.slug("kappa")]),
                    testing,
                    invented(.atom, "lambda", takes: [Census.Laws.slug("kappa")]),
                ]
            )
            return [
                .init(
                    "a package that takes a peer whose dependency tests with the package is found, and one whose peer has no such dependency is not",
                    fleet,
                    asking: [.peerGlue],
                    finds: [
                        .init(
                            rule: .peerGlue,
                            package: Census.Laws.package("iota"),
                            detail:
                                "target Iota takes \(Census.Laws.package("theta").underlying); \(Census.Laws.package("kappa").underlying) tests with it (rule-codes/Issues#213)"
                        )
                    ]
                )
            ]
        }

        static var duplicates: [Self] {
            func declared(
                _ facts: Census.Revision.Facts,
                _ path: Census.Declaration.Path,
                kind: Census.Declaration.Kind = .struct,
                requirements: String = "",
                target: Package::Package.Target.Name? = nil
            ) -> Census.Revision.Facts {
                var facts = facts
                let package = facts.packages[0].id
                let target = target ?? facts.targets[0].name
                facts.declarations.append(
                    .init(
                        package: package,
                        target: target,
                        path: path,
                        kind: kind,
                        isInExtension: !requirements.isEmpty,
                        requirements: requirements,
                        file: .invented("Sources/\(target)/\(path).swift")
                    )
                )
                return facts
            }
            let nu = invented(.atom, "nu", types: ["Nu", "Nu.Value"])
            let xi = invented(.atom, "xi")
            var hidden = invented(.atom, "xi", targets: ["Xi", "Xi Internal"])
            hidden = declared(hidden, "Nu.Value", target: "Xi Internal")
            var reached = hidden
            reached.requirements.append(.init(package: Census.Laws.package("xi"), target: "Xi", kind: .target, name: "Xi Internal"))
            return [
                .init(
                    "a duplicated path falls on the package that does not claim it, and not on the one that does",
                    fleet([nu, declared(xi, "Nu.Value")]),
                    asking: [.duplicatePath],
                    finds: [.init(rule: .duplicatePath, package: Census.Laws.package("xi"), detail: "Nu.Value")]
                ),
                .init(
                    "a top-level type declared by two packages is left to rule codes lint",
                    fleet([nu, declared(declared(xi, "Nu"), "Rho"), declared(invented(.atom, "chi"), "Rho")]),
                    asking: [.duplicatePath],
                    finds: []
                ),
                .init(
                    "a duplicated path that no package claims falls on every package that declares it",
                    fleet([declared(nu, "Rho.Value"), declared(xi, "Rho.Value")]),
                    asking: [.duplicatePath],
                    finds: [
                        .init(rule: .duplicatePath, package: Census.Laws.package("nu"), detail: "Rho.Value"),
                        .init(rule: .duplicatePath, package: Census.Laws.package("xi"), detail: "Rho.Value"),
                    ]
                ),
                .init(
                    "a standard does not claim the path of its concept without `standard`: the path falls on it alone",
                    fleet([nu, invented(.standard, "nu-standard", types: ["Nu", "Nu.Value"])]),
                    asking: [.duplicatePath],
                    finds: [.init(rule: .duplicatePath, package: Census.Laws.package("nu-standard"), detail: "Nu.Value")]
                ),
                .init(
                    "a claim is read from the path's first component: a document under an authority's namespace is claimed by the name that holds the authority",
                    fleet(
                        [
                            declared(invented(.standard, "abc-1234", types: ["ABC"]), "Authority.ABC.1234.Value"),
                            declared(invented(.standard, "authority-abc-1234", types: ["Authority"]), "Authority.ABC.1234.Value"),
                        ]
                    ),
                    asking: [.duplicatePath],
                    finds: [.init(rule: .duplicatePath, package: Census.Laws.package("abc-1234"), detail: "Authority.ABC.1234.Value")]
                ),
                .init(
                    "two types of one path under different requirements are two types, and under the same requirements one",
                    fleet(
                        [
                            declared(nu, "Nu.Rho", requirements: "Tag == Nu"),
                            declared(declared(xi, "Nu.Rho", requirements: "Tag == Xi"), "Nu.Sigma", requirements: "Tag == Nu"),
                            declared(invented(.atom, "chi"), "Nu.Sigma", requirements: "Tag == Nu"),
                        ]
                    ),
                    asking: [.duplicatePath],
                    finds: [
                        .init(rule: .duplicatePath, package: Census.Laws.package("chi"), detail: "Nu.Sigma where Tag == Nu"),
                        .init(rule: .duplicatePath, package: Census.Laws.package("xi"), detail: "Nu.Sigma where Tag == Nu"),
                    ]
                ),
                .init(
                    "a typealias duplicates a type, and a macro is no type",
                    fleet(
                        [
                            declared(nu, "Rho.Value", kind: .macro),
                            declared(declared(xi, "Nu.Value", kind: .typealias), "Rho.Value", kind: .macro),
                        ]
                    ),
                    asking: [.duplicatePath],
                    finds: [.init(rule: .duplicatePath, package: Census.Laws.package("xi"), detail: "Nu.Value")]
                ),
                .init(
                    "a declaration in a target no library product ships is not judged",
                    fleet([nu, hidden]),
                    asking: [.duplicatePath],
                    finds: []
                ),
                .init(
                    "a declaration in a target that a shipped target depends on is judged",
                    fleet([nu, reached]),
                    asking: [.duplicatePath],
                    finds: [.init(rule: .duplicatePath, package: Census.Laws.package("xi"), detail: "Nu.Value")]
                ),
            ]
        }

        static var glue: [Self] {
            func joining(_ name: String, _ declarations: [(Census.Declaration.Path, Census.Declaration.Kind)], isStatic: Bool) -> Census.Revision.Facts {
                var facts = invented(.composition, name, takes: [Census.Laws.slug("nu"), Census.Laws.slug("xi")], types: [])
                let (package, target) = (facts.packages[0].id, facts.targets[0].name)
                facts.declarations += declarations.map { path, kind in
                    .init(
                        package: package,
                        target: target,
                        path: path,
                        kind: kind,
                        cases: kind == .enum ? .zero : nil,
                        file: .invented("Sources/\(target)/\(path).swift")
                    )
                }
                let owner: Census.Declaration.Path = declarations.first?.0 ?? "Nu"
                facts.members.append(
                    .init(
                        package: package,
                        target: target,
                        owner: owner,
                        isInExtension: !isStatic,
                        name: "joined()",
                        isStatic: isStatic,
                        file: .invented("Sources/\(target)/Joined.swift")
                    )
                )
                return facts
            }
            return [
                .init(
                    "a package of extensions alone is glue, as is one of an enum without cases and its static functions; one with a struct or a macro is not",
                    fleet(
                        [
                            invented(.atom, "nu"),
                            invented(.atom, "xi"),
                            joining("nu-xi", [], isStatic: false),
                            joining("xi-nu", [("XiNu", .enum)], isStatic: true),
                            joining("nu-rho", [("NuRho", .struct)], isStatic: false),
                            joining("nu-sigma", [("NuSigma", .macro)], isStatic: false),
                            invented(.composition, "tau", types: []),
                        ]
                    ),
                    asking: [.gluePackage],
                    finds: [
                        .init(rule: .gluePackage, package: Census.Laws.package("nu-xi"), detail: "nuxi"),
                        .init(rule: .gluePackage, package: Census.Laws.package("xi-nu"), detail: "xinu"),
                    ]
                ),
                .init(
                    """
                    a library of class extensions is glue by design: glue package does not ask it, the same package that \
                    states no such class is asked, and a package that takes it is judged as before
                    """,
                    fleet(
                        [
                            invented(.atom, "nu"),
                            invented(.atom, "xi"),
                            joining("nu-xi", [], isStatic: false),
                            extended(joining("xi-nu", [], isStatic: false)),
                            invented(.atom, "zeta", takes: [Census.Laws.slug("xi-nu")]),
                        ]
                    ),
                    asking: [.gluePackage],
                    finds: [
                        .init(rule: .gluePackage, package: Census.Laws.package("nu-xi"), detail: "nuxi")
                    ],
                    ordered: false
                ),
            ]
        }

        static func extended(_ facts: Census.Revision.Facts) -> Census.Revision.Facts {
            var facts = facts
            facts.class = .extensions
            return facts
        }

        static var kinds: [Self] {
            let phi = invented(.atom, "phi")
            func kind(_ name: String, _ path: Census.Declaration.Path, takes: [GitHub.API.Repository.Slug] = []) -> Census.Revision.Facts {
                invented(.atom, name, takes: [Census.Laws.slug("phi")] + takes, types: [path])
            }
            var sheltered = kind("phi-chi", "Phi.Chi")
            sheltered.gate(.init(Census.Laws.identity("phi")))
            var gated = kind("phi-omega", "Phi.Omega", takes: [Census.Laws.slug("upsilon")])
            gated.gate(.init(Census.Laws.identity("upsilon")))
            return [
                .init(
                    "a kind folds in round 1, and one that takes a sibling kind folds in the round after it",
                    fleet([phi, kind("phi-sigma", "Phi.Sigma", takes: [Census.Laws.slug("phi-tau")]), kind("phi-tau", "Phi.Tau")]),
                    asking: [.kindPackage],
                    finds: [
                        .init(rule: .kindPackage, package: Census.Laws.package("phi-sigma"), detail: Census.Laws.package("phi").underlying),
                        .init(rule: .kindPackage, package: Census.Laws.package("phi-tau"), detail: Census.Laws.package("phi").underlying),
                    ],
                    kinds: [
                        .init(package: Census.Laws.package("phi-sigma"), parent: Census.Laws.package("phi"), standing: .fold, round: 2),
                        .init(package: Census.Laws.package("phi-tau"), parent: Census.Laws.package("phi"), standing: .fold, round: 1),
                    ]
                ),
                .init(
                    "of two kinds that would each fold alone, the one that folds first leaves the other on a cycle",
                    fleet(
                        [
                            phi, sheltered, kind("phi-psi", "Phi.Psi", takes: [Census.Laws.slug("upsilon")]),
                            invented(.atom, "upsilon", takes: [Census.Laws.slug("phi-chi")]),
                        ]
                    ),
                    asking: [.kindPackage],
                    finds: [.init(rule: .kindPackage, package: Census.Laws.package("phi-chi"), detail: Census.Laws.package("phi").underlying)],
                    kinds: [
                        .init(package: Census.Laws.package("phi-chi"), parent: Census.Laws.package("phi"), standing: .fold, round: 1),
                        .init(package: Census.Laws.package("phi-psi"), parent: Census.Laws.package("phi"), standing: .cycle),
                    ]
                ),
                .init(
                    "a kind of an atom that takes a library that is no atom stands on class, and a gated edge keeps a kind from folding as any other",
                    fleet(
                        [
                            phi, gated, kind("phi-rho", "Phi.Rho", takes: [Census.Laws.slug("omicron")]),
                            invented(.standard, "omicron"),
                            invented(.atom, "upsilon", takes: [Census.Laws.slug("phi")]),
                        ]
                    ),
                    asking: [.kindPackage],
                    finds: [],
                    kinds: [
                        .init(package: Census.Laws.package("phi-omega"), parent: Census.Laws.package("phi"), standing: .cycle),
                        .init(package: Census.Laws.package("phi-rho"), parent: Census.Laws.package("phi"), standing: .class),
                    ]
                ),
            ]
        }

        static var manifests: [Self] {
            var nu = invented(.atom, "nu")
            nu.failures += [
                .init(package: .init("\(Census.Laws.package("nu"))/Examples"), reason: "invented: no manifest"),
                .init(package: .init("\(Census.Laws.package("nu"))/Tests/Fixture"), reason: "invented: a fixture"),
            ]
            return [
                .init(
                    "a manifest of a library that does not evaluate is found, and one under Tests is not",
                    fleet([nu]),
                    asking: [.unreadManifest],
                    finds: [.init(rule: .unreadManifest, package: .init("\(Census.Laws.package("nu"))/Examples"), detail: "invented: no manifest")]
                )
            ]
        }

        static var computing: [Self] {
            func takes(_ class: Census.Repository.Class, _ name: String, _ taken: String...) -> Census.Revision.Facts {
                invented(`class`, name, takes: taken.map { Census.Laws.slug($0) })
            }
            var extensions = takes(.extensions, "standard-library-extensions", "nu")
            extensions.dependencies.append(
                .init(
                    package: Census.Laws.package("standard-library-extensions"),
                    identity: "outside",
                    location: "https://github.com/invented/outside.git"
                )
            )
            return [
                .init(
                    "a standard takes only atoms and standards",
                    fleet(
                        [
                            invented(.atom, "nu"),
                            invented(.standard, "xi"),
                            invented(.extensions, "standard-library-extensions"),
                            takes(.composition, "pi", "xi"),
                            takes(.standard, "alpha", "pi", "nu", "xi", "standard-library-extensions"),
                        ]
                    ),
                    asking: [.standardDependency],
                    finds: [
                        .init(
                            rule: .standardDependency,
                            package: Census.Laws.package("alpha"),
                            detail: "takes \(Census.Laws.package("pi").underlying) (composition)"
                        )
                    ]
                ),
                .init(
                    "standard-library-extensions takes no package, of the fleet or outside it",
                    fleet([invented(.atom, "nu"), extensions]),
                    asking: [.extensionsDependency],
                    finds: [
                        .init(
                            rule: .extensionsDependency,
                            package: Census.Laws.package("standard-library-extensions"),
                            detail: "takes invented/outside"
                        ),
                        .init(
                            rule: .extensionsDependency,
                            package: Census.Laws.package("standard-library-extensions"),
                            detail: "takes \(Census.Laws.slug("nu").description.lowercased())"
                        ),
                    ],
                    ordered: false
                ),
            ]
        }

        static var spelling: [Self] {
            var nu = invented(.atom, "nu", targets: ["Nu", "Nu test support", "Nu core"])
            nu.products.append(.init(package: Census.Laws.package("nu"), name: "Nu test support", targets: ["Nu test support"]))
            nu.declarations.append(
                .init(package: Census.Laws.package("nu"), target: "Nu test support", path: "Xi.Value", file: "Sources/Nu test support/Xi.swift")
            )
            var pi = invented(.standard, "pi")
            pi.dependencies.append(
                .init(
                    package: Census.Laws.package("pi"),
                    identity: .init(Census.Laws.identity("omicron")),
                    location: "https://github.com/\(Census.Laws.slug("omicron").description.uppercased()).git"
                )
            )
            pi.requirements.append(.init(package: Census.Laws.package("pi"), target: "Pi", name: "Omicron", provider: .init(Census.Laws.identity("omicron"))))
            return [
                .init(
                    "a target named in another case is no Test Support target",
                    fleet([nu, invented(.atom, "xi", types: ["Xi", "Xi.Value"])]),
                    asking: [.duplicatePath],
                    finds: [.init(rule: .duplicatePath, package: Census.Laws.package("nu"), detail: "Xi.Value")]
                ),
                .init(
                    "a dependency's URL names its repository whatever the case it is written in",
                    fleet([pi, invented(.composition, "omicron", takes: [Census.Laws.slug("xi")]), invented(.standard, "xi")]),
                    asking: [.standardDependency],
                    finds: [
                        .init(
                            rule: .standardDependency,
                            package: Census.Laws.package("pi"),
                            detail: "takes \(Census.Laws.package("omicron").underlying) (composition)"
                        )
                    ]
                ),
            ]
        }

        static func invented(
            _ class: Census.Repository.Class,
            _ words: String,
            takes: [GitHub.API.Repository.Slug] = [],
            targets: [Package::Package.Target.Name]? = nil,
            types: [Census.Declaration.Path]? = nil
        ) -> Census.Revision.Facts {
            let capitalized = words.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst() }
            let primary = Package::Package.Target.Name(capitalized.joined(separator: " "))
            return Census.Laws.library(
                `class`,
                words,
                dependencies: takes,
                products: [.init(primary.underlying)],
                targets: targets ?? [primary],
                types: types ?? [.init([capitalized.joined()])]
            )
        }

        static func fleet(_ revisions: [Census.Revision.Facts]) -> Census.Run.Reading {
            .init(name: "invented", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: revisions)
        }

        static func fleet(
            with organization: GitHub.API.Owner.Login = Census.Laws.organization,
            class: Census.Repository.Class?
        ) -> Census.Run.Reading {
            var reading = Census.Run.Reading.sound
            let offender = Census.Revision.Facts.invented(
                organization: organization,
                name: "omega",
                class: `class`,
                dependencies: [Census.Laws.slug("gamma")],
                products: ["Omega Core"],
                targets: ["Omega Core"],
                types: ["Alpha.Beta"]
            )
            reading.revisions.append(offender)
            return reading
        }

        static func judged(_ package: Census.Package.ID) -> [Census.Finding] {
            [.init(rule: .duplicatePath, package: package, detail: "Alpha.Beta")]
        }

        static func fleet(nesting path: Census.Package.ID) -> Census.Run.Reading {
            var reading = Census.Run.Reading.sound
            reading.revisions[0].hold(
                .init(id: path, name: "Nested", isNested: true, tools: .init(major: 6, minor: 4, patch: 0)),
                dependencies: [Census.Laws.slug("gamma")],
                products: ["Nested Core"],
                targets: ["Nested Core"],
                types: ["Alpha.Beta"]
            )
            return reading
        }
    }

    extension Census.Laws.Case {
        static var traits: [Self] {
            let router = Census.Revision.Facts.library("router", targets: ["Router", "Router Reply"], gated: ["Router Reply": ["Either"]])
            let mcp = Census.Revision.Facts.library("mcp", targets: ["MCP Server", "MCP Server HTTP"], gated: ["MCP Server HTTP": ["HTTP"]])
            var posix = Census.Revision.Facts.library(
                "posix",
                targets: ["POSIX Kernel", "POSIX Kernel Glob"],
                products: ["POSIX Kernel"],
                gated: ["POSIX Kernel Glob": ["Glob"]]
            )
            let exported = Census.Import(package: posix.packages[0].id, target: "POSIX Kernel", module: "POSIX_Kernel_Glob", isExported: true)
            posix.imports.append(exported)
            var unexported = posix
            unexported.imports.removeAll { $0 == exported }
            var defaulted = router
            defaulted.traits.append(.init(package: defaulted.packages[0].id, name: "default", enables: ["Either"]))

            func site(_ name: GitHub.API.Repository.Name, takes product: Package::Package.Product.Name, of provider: Census.Revision.Facts, asking traits: [String]) -> Census.Revision.Facts {
                Census.Revision.Facts.consumer(name, takes: product, of: provider, asking: traits)
            }
            func fleet(_ revisions: [Census.Revision.Facts]) -> Census.Run.Reading {
                .init(name: "invented", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: revisions)
            }
            var conditioned = unexported
            conditioned.requirements.append(
                .init(package: conditioned.packages[0].id, target: "POSIX Kernel", name: "Loader", provider: "loader", traits: ["Glob"])
            )
            let either = Census.Revision.Facts.library("either", targets: ["Either"], gated: [:])
            func walking(importing conditions: [String]) -> Census.Run.Reading {
                var walk = Census.Revision.Facts.consumer("walk", takes: "Either", of: either, asking: [])
                let package = walk.packages[0].id
                walk.traits.append(.init(package: package, name: "Walk"))
                walk.requirements = [.init(package: package, target: "walk Tests", name: "Either", provider: "either")]
                walk.imports += conditions.map { .init(package: package, target: "walk Tests", module: "Either", condition: $0) }
                return fleet([either, walk])
            }
            let both: [Census.Rule] = [.unnamedTrait, .unneededTrait]
            func built(asking traits: [String], as class: Census.Repository.Class?) -> Census.Run.Reading {
                var app = Census.Revision.Facts.consumer("app", takes: "POSIX Kernel", of: posix, asking: traits, above: ["kernel"])
                app.class = `class`
                return fleet([posix, site("kernel", takes: "POSIX Kernel", of: posix, asking: ["default", "Glob"]), app])
            }
            return [
                .init(
                    "a built package that names a library with a trait, and not with one a package below it asks, is found",
                    built(asking: ["default", "Invented"], as: .product),
                    asking: [.unnamedTrait],
                    finds: [.init(rule: .unnamedTrait, package: "stack/app", detail: "stack/posix: Glob, which stack/kernel asks")]
                ),
                .init(
                    "a built package that names every trait its graph asks of a library is not found",
                    built(asking: ["default", "Glob"], as: .host),
                    asking: both,
                    finds: []
                ),
                .init(
                    "a built package that names a library with no trait of its own is not found",
                    built(asking: ["default"], as: .product),
                    asking: both,
                    finds: []
                ),
                .init(
                    "a library that does not name a trait a package below it asks is not found: it is not what is built",
                    built(asking: ["default", "Invented"], as: nil),
                    asking: [.unnamedTrait],
                    finds: []
                ),
                .init(
                    "a manifest that takes a product behind a trait and does not ask for it is found",
                    fleet([router, site("site", takes: "Router Reply", of: router, asking: ["default"])]),
                    asking: both,
                    finds: [.init(rule: .unnamedTrait, package: "stack/site", detail: "router: Either for Router Reply")]
                ),
                .init(
                    "a manifest that asks for the trait of a product it takes is not found",
                    fleet([router, site("site", takes: "Router Reply", of: router, asking: ["default", "Either"])]),
                    asking: both,
                    finds: []
                ),
                .init(
                    "a manifest whose default traits enable the trait is not found",
                    fleet([defaulted, site("site", takes: "Router Reply", of: defaulted, asking: ["default"])]),
                    asking: both,
                    finds: []
                ),
                .init(
                    "an MCP server's product behind HTTP needs HTTP",
                    fleet([mcp, site("client", takes: "MCP Server HTTP", of: mcp, asking: ["default"])]),
                    asking: both,
                    finds: [.init(rule: .unnamedTrait, package: "stack/client", detail: "mcp: HTTP for MCP Server HTTP")]
                ),
                .init(
                    "an MCP server's product behind HTTP, asked with HTTP, is not found",
                    fleet([mcp, site("client", takes: "MCP Server HTTP", of: mcp, asking: ["HTTP"])]),
                    asking: both,
                    finds: []
                ),
                .init(
                    "a trait that gates only what a product re-exports is needed by who asks for it, and not required",
                    fleet([posix, site("kernel", takes: "POSIX Kernel", of: posix, asking: ["default", "Glob"])]),
                    asking: both,
                    finds: []
                ),
                .init(
                    "a trait that gates nothing a manifest takes is not needed",
                    fleet([unexported, site("kernel", takes: "POSIX Kernel", of: unexported, asking: ["default", "Glob"])]),
                    asking: both,
                    finds: [.init(rule: .unneededTrait, package: "stack/kernel", detail: "posix: Glob")]
                ),
                .init(
                    "a trait that conditions a product dependency of a target a manifest takes is needed",
                    fleet([conditioned, site("kernel", takes: "POSIX Kernel", of: conditioned, asking: ["default", "Glob"])]),
                    asking: both,
                    finds: []
                ),
                .init(
                    "a trait a package below asks of the same dependency is needed: one build turns it on",
                    fleet([
                        unexported,
                        site("kernel", takes: "POSIX Kernel", of: unexported, asking: ["default", "Glob"]),
                        Census.Revision.Facts.consumer(
                            "file-system",
                            takes: "POSIX Kernel",
                            of: unexported,
                            asking: ["default", "Glob"],
                            above: ["kernel"]
                        ),
                    ]),
                    asking: [.unneededTrait],
                    finds: [.init(rule: .unneededTrait, package: "stack/kernel", detail: "posix: Glob")]
                ),
                .init(
                    "a product a target imports only under a trait, taken with no condition, is found",
                    walking(importing: ["Walk"]),
                    asking: [.unconditionedTraitDependency],
                    finds: [.init(rule: .unconditionedTraitDependency, package: "stack/walk", detail: "Walk: stack/either for walk Tests")]
                ),
                .init(
                    "a product a target also imports with no condition is not found",
                    walking(importing: ["Walk", ""]),
                    asking: [.unconditionedTraitDependency],
                    finds: []
                ),
            ]
        }
    }
#endif
