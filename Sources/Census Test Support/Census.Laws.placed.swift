#if Store && Rules
    public import Census
    import Census_Rules
    import Census_Store
    import Git
    public import ISO_9075_Call_Level_Interface
    import Package
    import Path
    import Tagged
    import Time

    extension Census.Laws {
        public static func placed<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            typealias Extension = (type: Census.Declaration.Path, peer: Swift.String)
            var resolved: [Census.Reference.Resolved] = []
            func made(
                _ words: Swift.String,
                _ types: [Census.Declaration.Path],
                extending extensions: [Extension] = [],
                needing needed: [(from: Census.Declaration.Path, peer: Swift.String)] = [],
                using used: [(from: Census.Declaration.Path, type: Census.Declaration.Path)] = [],
                opening opened: [Census.Declaration.Path] = []
            ) -> Census.Revision.Facts {
                let target: Package::Package.Target.Name = "Parts"
                let file = Path.invented("Sources/Parts/Parts.swift")
                var facts = library(.atom, words, products: ["Parts"], targets: [target], types: [])
                facts.declarations = types.map { .init(package: package(words), target: target, path: $0, kind: .struct, file: file) }
                facts.declarations += extensions.filter { $0.peer == words }.map {
                    .init(package: package(words), target: "Peer", path: $0.type, kind: .enum, file: file)
                }
                facts.declarations += opened.map { .init(package: package(words), target: "Peer", path: $0, kind: .enum, file: file) }
                facts.members = (types + extensions.map(\.type)).map { owner in
                    .init(package: package(words), target: target, owner: owner, kind: .var, name: "value", file: file)
                }
                facts.extensions = (extensions.map(\.type) + opened).map { .init(package: package(words), target: target, extended: $0, file: file) }
                func named(_ from: Census.Declaration.Path, _ position: Census.Reference.Position, _ type: Census.Declaration.Path, _ peer: Swift.String) {
                    resolved.append(
                        .init(
                            package: package(words),
                            target: target,
                            from: from,
                            member: "",
                            position: position,
                            type: type,
                            declaring: .init(package: package(peer), target: "Peer")
                        )
                    )
                }
                for each in types { named(each, .stored, "Value", "elsewhere") }
                for each in extensions { named(each.type, .extension, each.type, each.peer) }
                for each in needed { named(each.from, .stored, "Value", each.peer) }
                for each in used { named(each.from, .stored, each.type, words) }
                for each in opened { named(types[0], .extension, each, words) }
                return facts
            }
            let right: [Census.Revision.Facts] = [
                made("http-server", ["HTTP.Server", "HTTP.Server.Origin"]),
                made("secret", ["Secret", "Secret.Token"]),
                made("postgresql", ["PostgreSQL", "PostgreSQL.Collation"]),
                made("sql", ["SQL", "SQL.Batch", "SQL.Observation"]),
                made("clock", ["Clock.Any", "Clock.Wall"]),
                made("environment", [], extending: [("Interface.Unimplemented", "interface"), ("Interface.Unimplemented.Answer", "interface")]),
                made(
                    "http-router",
                    ["HTTP.Query.Form", "HTTP.Body.Form"],
                    extending: [("HTTP.Query", "http-router"), ("HTTP.Body", "http-router")]
                ),
                made(
                    "melon",
                    ["Melon.Key"],
                    extending: [("Values", "dependency"), ("Context", "dependency")],
                    using: [("Values", "Melon.Key")],
                    opening: ["Melon"]
                ),
            ]
            let wrong: [Census.Revision.Facts] = [
                made("quince", ["Quince", "Pear"]),
                made("kiwi", ["Kiwi", "Kiwi.Wire"], needing: [("Kiwi.Wire", "socket")]),
                made("lime", [], extending: [("Text", "text"), ("Time", "time")]),
                made("mango", ["Mango"], extending: [("Text", "text")]),
                made("olive", [], extending: [("Pit.Stone", "olive"), ("Time", "time")]),
            ]
            let store = Census.Store(database)
            _ = try await store.ingest(
                .init(
                    judging: .init(name: "placed", at: .init(secondsSinceUnixEpoch: 1_795_000_300), revisions: right + wrong, resolved: resolved)
                )
            )
            _ = try await store.derive()
            let found = try await Census.Rules(database).findings(of: [.unlinkedParts]).map(\.package).sorted { $0.underlying < $1.underlying }
            let expected = ["kiwi", "lime", "mango", "olive", "quince"].map { package($0) }
            guard found != expected else { return [] }
            let law = """
                a kind of the library's root type that needs nothing more, and glue over one package's types, stand in no part apart; two concepts, \
                a kind with its own dependency and glue over two packages do
                """
            return [.init(law: law, expected: "\(expected)", actual: "\(found)")]
        }
    }
#endif
