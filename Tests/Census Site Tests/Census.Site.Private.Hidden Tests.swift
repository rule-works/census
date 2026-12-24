#if Site && MCP && ISO_9075
    import Cardinal
    import Census
    import Census_MCP
    @testable import Census_Pages
    import Census_Site
    import Census_Store
    import Census_Test_Support
    import Git
    import GitHub_API
    import IETF_RFC_9110
    import JSON
    import Model_Context_Protocol_Server
    import Path
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    extension `Census.Site Tests`.Private {
        static let inner: Census.Repository.ID = "stack/inner-sand"
        static let unplaced: Census.Repository.ID = "stack/stray-gull"
        static let below: Census.Repository.ID = "stack/under-ash"
        static let unknown: Census.Repository.ID = "stack/ghost-tern"
        static let unseen = ["hush-mint", "inner-sand", "stray-gull", "under-ash", "ghost-tern"]

        static func facts(_ name: GitHub.API.Repository.Name, taking: [String], mentioning: Bool) throws -> Census.Revision.Facts {
            var facts = Census.Revision.Facts.invented(
                organization: "stack",
                name: name,
                dependencies: taking.map { .init($0)! },
                products: [.init(name.underlying)],
                targets: [.init(name.underlying)],
                types: ["Plain"]
            )
            if mentioning {
                facts.mentions = [
                    .init(
                        package: facts.packages[0].id,
                        target: .init(name.underlying),
                        file: try Path(validating: "Sources/\(name.underlying)/Use.swift"),
                        name: "run",
                        lines: [2]
                    )
                ]
            }
            return facts
        }

        static func crowded() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            let revisions = [
                try facts("open-plain", taking: ["stack/under-ash"], mentioning: false),
                try facts("under-ash", taking: [], mentioning: false),
                try facts("hush-mint", taking: ["stack/open-plain"], mentioning: true),
                try facts("inner-sand", taking: ["stack/open-plain"], mentioning: true),
                try facts("stray-gull", taking: ["stack/open-plain"], mentioning: true),
            ]
            _ = try await store.ingest(.init(name: "crowded", at: .init(secondsSinceUnixEpoch: 1_000), revisions: revisions))
            func placement(_ repository: Census.Repository.ID, _ visibility: GitHub.API.Repository.Visibility) -> Census.Placement {
                .init(
                    repository: .init(repository.underlying)!,
                    visibility: visibility,
                    archived: false,
                    statement: .init(
                        class: .atom,
                        exceptions: [.init(kind: .linux, issue: .init("\(repository.underlying)#7")!, who: "owner")]
                    )
                )
            }
            _ = try await store.place(
                .init(
                    owners: ["stack"],
                    placements: [placement(open, .public), placement(closed, .private), placement(inner, .internal), placement(below, .private)],
                    at: .init(secondsSinceUnixEpoch: 1_000),
                    complete: true
                )
            )
            let at = Time.Instant(secondsSinceUnixEpoch: 4_000)
            for (index, repository) in [open, closed, inner, unplaced].enumerated() {
                _ = try await store.record(
                    .sited(
                        at: 3_000 + Int64(index),
                        repository: repository,
                        head: .invented(1),
                        found: [("forwarder", 2)],
                        findings: repository == open ? 2 : 30
                    )
                )
                _ = try await store.record(
                    Census.Harness(
                        tool: "fix",
                        run: "https://invented.example/runs/7",
                        rule: "forwarder",
                        at: at,
                        results: [
                            .init(
                                repository: repository,
                                head: .invented(1),
                                tool: "fix",
                                verdict: "kept",
                                reason: "",
                                before: 1,
                                after: 0,
                                run: "https://invented.example/runs/7",
                                at: at
                            )
                        ]
                    )
                )
            }
            for repository in [open, closed, inner, unplaced, unknown] {
                _ = try await store.record(
                    Census.Interface(
                        repository: repository,
                        head: .invented(1),
                        platform: "linux",
                        run: "https://invented.example/runs/9",
                        at: at,
                        symbols: [.init(module: "Plain", kind: "struct", name: "Plain.Kept", declaration: "public struct Kept")]
                    )
                )
            }
            for repository in [open, below] {
                _ = try await store.record(
                    Census.Testing(
                        repository: repository,
                        head: .invented(1),
                        platform: "linux",
                        run: "https://invented.example/runs/8",
                        at: at,
                        counts: Census.Testing.Rule.allCases.map { .init(rule: $0, findings: 1) },
                        bodies: [
                            .init(
                                name: repository == open ? "holds" : "under-ash holds",
                                file: .init("Tests/Plain Tests.swift"),
                                line: 3,
                                digest: "same"
                            )
                        ]
                    )
                )
            }
            _ = try await store.derive()
            return database
        }

        @Test(.timeLimit(.minutes(1))) func `an internal, a private and an unplaced repository are in no public answer of any kind`() async throws {
            let database = try await Self.crowded()
            let pages = Census.Pages(database)
            let signed = Census.Pages(database, showing: [.public, .private, .internal])

            #expect(try await pages.harness(repository: nil, tool: nil).map(\.repository) == [Self.open])
            #expect(try await signed.harness(repository: nil, tool: nil).count == 4)
            #expect(try await pages.status().exceptions.map(\.repository) == [Self.open])
            #expect(try await Census.Store(database).exceptions(showing: [.public]).map(\.repository) == [Self.open])
            let counted = try await pages.rules(repository: nil, tool: nil, rule: "forwarder")
            #expect(counted.counts.map(\.repository) == [Self.open])
            #expect(counted.totals.map(\.findings) == [2])
            #expect(try await pages.mentions(module: "open-plain", name: "run", limit: nil, after: nil).uses.isEmpty)
            #expect(try await signed.mentions(module: "open-plain", name: "run", limit: nil, after: nil).uses.count == 3)
            #expect(try await pages.tests(repository: Self.open).copies.isEmpty)
            #expect(try await signed.tests(repository: Self.open).copies.count == 1)

            let found = try await pages.declarations(words: "Kept", limit: nil).json.serialize()
            #expect(found.contains("open-plain"))
            #expect(try await signed.declarations(words: "Kept", limit: nil).json.serialize().contains("hush-mint"))
            await #expect(throws: Census.Absence.notFound) { try await pages.symbols(repository: Self.unknown) }
            #expect(try await signed.symbols(repository: Self.unknown).repository == Self.unknown)

            let site = Census.Site(pages: pages)
            let asked = [Self.open, Self.closed, Self.inner, Self.unplaced, Self.below, Self.unknown]
            var addresses = asked.flatMap(Self.addresses)
            addresses += ["/repositories/mentions.json?module=open-plain&name=run", "/repositories/declarations.json?words=Kept"]
            for address in addresses {
                let answer = `Census.Site Tests`.text(await `Census.Site Tests`.get(address, from: site)).lowercased()
                for name in Self.unseen where !address.contains(name) {
                    #expect(!answer.contains(name), "\(address) names \(name)")
                }
            }
            let server = Census.MCP.server(pages, version: "invented")
            var arguments: [JSON] = asked.map { .object([("repository", .string($0.underlying))]) }
            arguments += [
                .object([]),
                .object([("module", .string("open-plain")), ("name", .string("run"))]),
                .object([("words", .string("Kept"))]),
                .object([("rule", .string("forwarder"))]),
            ]
            for tool in server.tools {
                for argument in arguments {
                    let result = String(describing: await tool.call(argument)).lowercased()
                    let given = argument.serialize().lowercased()
                    for name in Self.unseen where !given.contains(name) {
                        #expect(!result.contains(name), "\(tool.definition.name) \(given) names \(name)")
                    }
                }
            }
        }

        @Test func `a verdict's issue in a private repository is on no public finding`() {
            var finding = Census.Finding(rule: .bodyCopy, package: "stack/open-plain", detail: "Plain has the same body as Other")
            finding.verdict = .init(finding: finding, judgement: .rule, issue: .init("stack/hush-mint#3")!, reason: "invented")
            let shown = Census.Pages.shown(.init(findings: [finding], exceptions: [finding]), hiding: [Self.closed])
            #expect((shown.findings + shown.exceptions).map { $0.verdict?.issue } == [nil, nil])
            #expect((shown.findings + shown.exceptions).count == 2)
        }
    }
#endif
