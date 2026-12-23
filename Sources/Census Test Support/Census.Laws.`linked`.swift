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
        public static func linked<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            func file(_ target: Swift.String) -> Path { .invented("Sources/\(target)/\(target).swift") }
            func declared(_ words: Swift.String, _ target: Package::Package.Target.Name, _ path: Census.Declaration.Path) -> Census.Declaration {
                .init(package: package(words), target: target, path: path, kind: .struct, file: file(target.underlying))
            }
            func held(
                _ words: Swift.String,
                _ target: Package::Package.Target.Name,
                _ owner: Census.Declaration.Path,
                _ name: Swift.String,
                _ kind: Census.Member.Kind
            ) -> Census.Member {
                .init(package: package(words), target: target, owner: owner, kind: kind, name: name, file: file(target.underlying))
            }
            func called(
                _ words: Swift.String,
                _ target: Package::Package.Target.Name,
                from: Census.Declaration.Path,
                _ name: Swift.String,
                type: Swift.String = ""
            ) -> Census.Member.Call {
                .init(package: package(words), target: target, from: from, name: name, type: type, file: file(target.underlying))
            }
            func made(_ words: Swift.String, _ name: Package::Package.Target.Name, naming type: Swift.String) -> Census.Revision.Facts {
                var facts = library(.atom, words, products: [.init(name.underlying)], targets: [name], types: [])
                facts.declarations = [declared(words, name, "Sender")]
                facts.members = [held(words, name, "Fields", "init(_:)", .`init`)]
                facts.calls = [called(words, name, from: "Sender", "init(_:)", type: type)]
                return facts
            }
            var lime = library(.atom, "lime", products: ["Lime", "Lime Command"], targets: ["Lime", "Lime Command"], types: [])
            lime.declarations = [declared("lime", "Lime", "Web"), declared("lime", "Lime Command", "Command")]
            lime.members = [held("lime", "Lime Command", "Web", "network", .var)]
            lime.calls = [called("lime", "Lime Command", from: "Command", "network")]
            var mango = library(.atom, "mango", products: ["Mango"], targets: ["Mango"], types: [])
            mango.declarations = [declared("mango", "Mango", "Mango"), declared("mango", "Mango", "Mango.Wire")]
            mango.members = [held("mango", "Mango", "Mango", "init()", .`init`)]
            func expanded(_ words: Swift.String, _ name: Package::Package.Target.Name) -> Census.Revision.Facts {
                var facts = library(.atom, words, products: [.init(name.underlying)], targets: [name], types: [])
                facts.declarations = [declared(words, name, "Sender")]
                facts.members = [held(words, name, [], "_held()", .func)]
                return facts
            }
            let revisions = [
                made("kiwi", "Kiwi", naming: "Fields"), made("quince", "Quince", naming: "Other"), lime, mango,
                expanded("date", "Date"), expanded("fig", "Fig"),
            ]
            let written: Swift.Set<Census.Parts.Written> = [.init(package: package("date"), target: "Date", name: "_held")]
            let resolved: [Census.Reference.Resolved] = revisions.flatMap { facts in
                facts.declarations.map { declaration in
                    .init(
                        package: declaration.package,
                        target: declaration.target,
                        from: declaration.path,
                        member: "",
                        position: .stored,
                        type: "Value",
                        declaring: .init(package: package("elsewhere"), target: "Elsewhere")
                    )
                }
            }
            let store = Census.Store(database)
            _ = try await store.ingest(
                .init(
                    judging: .init(name: "linked", at: .init(secondsSinceUnixEpoch: 1_795_000_200), revisions: revisions, resolved: resolved),
                    written: written
                )
            )
            _ = try await store.derive()
            let found = try await Census.Rules(database).findings(of: [.unlinkedParts]).map(\.package)
            let expected = [package("fig"), package("quince")]
            guard found != expected else { return [] }
            let law = "only a part that nothing links stands apart: not one an initializer, a member of another target, a namespace or the package's own macro links"
            return [.init(law: law, expected: "\(expected)", actual: "\(found)")]
        }
    }
#endif
