#if Inventory
    public import Census
    import GitHub_API
    import Package
    import Package_Manager_Model
    import Tagged
    import Text
    public import Time
    import Version

    extension Census.Run.Reading {
        public init(_ tables: Census.Inventory.Tables, name: Swift.String, at: Time.Instant) throws(Census.Inventory.Error) {
            var revisions: [Census.Revision.Facts] = []
            var repositories: [Swift.String: Int] = [:]
            try Census.Inventory.Tables.each(.repositories, of: tables) { row throws(Census.Inventory.Error) in
                let path = try row.string("path")
                let origin = try row.string("origin")
                let description = try row.string("description")
                let content = try row.string("content")
                let named = try row.string("named").split(separator: " ").map(String.init)
                let tested = try row.string("tested").split(separator: " ").map(String.init)
                repositories[path] = revisions.count
                revisions.append(
                    .init(
                        revision: .init(
                            repository: .init(
                                id: .init(path),
                                origin: GitHub.API.Repository.Slug(origin),
                                organization: .init(try row.string("organization"))
                            ),
                            commit: try row.commit("head"),
                            dirty: try row.bool("dirty")
                        ),
                        description: description.isEmpty ? nil : description,
                        source: content.isEmpty ? nil : .init(content: content, named: named, tested: tested)
                    )
                )
            }

            var packages: [Swift.String: Int] = [:]
            try Census.Inventory.Tables.each(.packages, of: tables) { row throws(Census.Inventory.Error) in
                let package = try row.string("package")
                guard let index = repositories[try row.string("repository")] else {
                    throw .orphan(row.table, row: row.index, package)
                }
                packages[package] = index
                guard let tools = Version.Tools(parsing: try row.string("tools_version")) else {
                    throw .column(row.table, row: row.index, "tools_version")
                }
                revisions[index].packages.append(
                    .init(id: .init(package), name: .init(try row.string("name")), isNested: try row.bool("nested"), tools: tools)
                )
            }
            func home(_ row: Census.Inventory.Row) throws(Census.Inventory.Error) -> (Census.Package.ID, Int) {
                let package = try row.string("package")
                guard let index = packages[package] else { throw .orphan(row.table, row: row.index, package) }
                return (.init(package), index)
            }

            try Census.Inventory.Tables.each(.packageDependencies, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].dependencies.append(
                    .init(
                        package: package,
                        identity: .init(try row.string("identity")),
                        kind: try row.word("kind"),
                        location: try row.string("location"),
                        requirement: try row.string("requirement"),
                        traits: try row.names("traits"),
                        conditions: try row.names("conditions")
                    )
                )
            }
            try Census.Inventory.Tables.each(.products, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].products.append(
                    .init(
                        package: package,
                        name: .init(try row.string("name")),
                        kind: try Self.kind(of: row),
                        targets: try row.names("targets").map { .init($0) }
                    )
                )
            }
            try Census.Inventory.Tables.each(.targets, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].targets.append(
                    .init(
                        package: package,
                        name: .init(try row.string("target")),
                        kind: try row.word("kind"),
                        path: try row.string("path").isEmpty ? nil : try row.path("path"),
                        files: try row.cardinal("files"),
                        lines: try row.cardinal("lines"),
                        gates: try row.names("gates"),
                        reads: try row.names("reads")
                    )
                )
            }
            try Census.Inventory.Tables.each(.types, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].declarations.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        path: try Self.path(of: row),
                        kind: try row.word("kind"),
                        access: try row.word("access"),
                        generics: try row.names("generic_parameters"),
                        associated: try row.names("associated_types"),
                        cases: try row.int("cases") < 0 ? nil : try row.cardinal("cases"),
                        stored: try row.cardinal("stored_properties"),
                        inherits: try row.types("inherits"),
                        aliased: try row.string("aliased"),
                        isInExtension: try row.bool("in_extension"),
                        isFrozen: try row.bool("frozen"),
                        staysUnfrozen: try row.bool("stays_unfrozen"),
                        requirements: try row.string("where_clause"),
                        module: try row.string("module_selector"),
                        condition: try row.string("condition"),
                        file: try row.path("file"),
                        line: try row.line("line"),
                        lastLine: try row.line("last_line")
                    )
                )
            }
            try Census.Inventory.Tables.each(.traits, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].traits.append(
                    .init(
                        package: package,
                        name: try row.string("name"),
                        enables: try row.names("enables")
                    )
                )
            }
            try Census.Inventory.Tables.each(.requirements, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].requirements.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        kind: try row.word("kind"),
                        name: try row.string("name"),
                        provider: try row.string("dependency_package").isEmpty ? nil : .init(try row.string("dependency_package")),
                        platforms: try row.names("platforms"),
                        traits: try row.names("traits")
                    )
                )
            }
            try Census.Inventory.Tables.each(.imports, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].imports.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        module: try row.string("module"),
                        access: try row.string("access").isEmpty ? nil : try row.word("access"),
                        isExported: try row.bool("exported"),
                        attributes: try row.names("attributes"),
                        condition: try row.string("condition"),
                        files: try row.cardinal("files")
                    )
                )
            }
            try Census.Inventory.Tables.each(.extensions, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].extensions.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        extended: try row.declared("extended"),
                        module: try row.string("module_selector"),
                        conformances: try row.types("conformances"),
                        requirements: try row.string("where_clause"),
                        surface: try row.cardinal("public_members"),
                        nested: try row.cardinal("nested_types"),
                        condition: try row.string("condition"),
                        file: try row.path("file"),
                        line: try row.line("line"),
                        lastLine: try row.line("last_line")
                    )
                )
            }
            try Census.Inventory.Tables.each(.members, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                let parameters = try row.types("parameter_types", separator: ", ")
                guard parameters.count == (try row.int("parameters")) else {
                    throw .column(row.table, row: row.index, "parameter_types")
                }
                let names = try row.names("parameter_names")
                guard names.count == parameters.count else { throw .column(row.table, row: row.index, "parameter_names") }
                let defaults =
                    parameters.isEmpty
                    ? [] : try row.string("parameter_defaults").split(separator: "\n", omittingEmptySubsequences: false).map(Swift.String.init)
                guard defaults.count == parameters.count else {
                    throw .column(row.table, row: row.index, "parameter_defaults")
                }
                var words: [Swift.String] = []
                do throws(Census.Inventory.Error) {
                    words = try row.string("words").split(separator: "\n").map(Swift.String.init)
                } catch {
                }
                let isSynthesizable = row.flag("synthesizable")
                revisions[index].members.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        owner: try row.declared("owner"),
                        isInExtension: try row.bool("in_extension"),
                        kind: try row.word("kind"),
                        name: try row.string("name"),
                        access: try row.word("access"),
                        isStatic: try row.bool("static"),
                        isMutating: try row.bool("mutating"),
                        isAsync: try row.bool("async"),
                        thrown: try row.string("throws"),
                        generics: try row.names("generic_parameters"),
                        parameters: parameters,
                        names: names,
                        defaults: defaults,
                        result: try row.string("result"),
                        isStored: try row.bool("stored"),
                        hasLogic: try row.bool("logic"),
                        isWrittenOut: try row.bool("written_out"),
                        isLiteral: try row.bool("literal"),
                        digest: .init(try row.string("digest")),
                        words: words,
                        condition: try row.string("condition"),
                        file: try row.path("file"),
                        line: try row.line("line"),
                        lastLine: try row.line("last_line"),
                        isSynthesizable: isSynthesizable
                    )
                )
            }
            try Census.Inventory.Tables.each(.memberUses, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].uses.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        name: try row.string("name"),
                        count: try row.cardinal("count")
                    )
                )
            }
            try Census.Inventory.Tables.each(.memberCalls, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].calls.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        from: try row.declared("from"),
                        member: try row.string("member"),
                        name: try row.string("name"),
                        type: try row.string("type"),
                        file: try row.path("file"),
                        count: try row.cardinal("count")
                    )
                )
            }
            try Census.Inventory.Tables.each(.references, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].references.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        from: try row.declared("from"),
                        member: try row.string("member"),
                        written: .init(written: try row.string("written")),
                        position: try row.word("position"),
                        isGeneric: try row.bool("generic_parameter"),
                        count: try row.cardinal("count")
                    )
                )
            }
            try Census.Inventory.Tables.each(.locks, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].locks.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        owner: try row.declared("owner"),
                        name: try row.string("name"),
                        type: try row.string("type"),
                        reason: try row.string("reason"),
                        file: try row.path("file"),
                        line: try row.line("line")
                    )
                )
            }
            try Census.Inventory.Tables.each(.bodies, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                let highest = try row.string("highest")
                revisions[index].bodies.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        owner: try row.declared("owner"),
                        member: try row.string("member"),
                        highest: highest.isEmpty ? nil : .init(highest)
                    )
                )
            }
            try Census.Inventory.Tables.each(.parts, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                let target = Package::Package.Target.Name(try row.string("target"))
                let part = Census.Part(
                    declarations: try row.string("declarations").split(separator: "\n").map(Swift.String.init),
                    users: try row.names("users"),
                    isTraced: try row.bool("traced")
                )
                var parts = [part]
                if let last = revisions[index].parts.last, last.package == package, last.target == target {
                    parts = last.parts + parts
                    revisions[index].parts.removeLast()
                }
                revisions[index].parts.append(.init(package: package, target: target, parts: parts))
            }
            try Census.Inventory.Tables.each(.passages, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                let target = Package::Package.Target.Name(try row.string("target"))
                let declaration = try row.string("declaration")
                let kind: Census.Passage.Kind = try row.word("kind")
                revisions[index].passages += try row.names("digests").map {
                    .init(package: package, target: target, declaration: declaration, kind: kind, digest: .init($0))
                }
            }
            try Census.Inventory.Tables.each(.mentions, of: tables) { row throws(Census.Inventory.Error) in
                let (package, index) = try home(row)
                revisions[index].mentions.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        file: try row.path("file"),
                        name: try row.string("name"),
                        lines: try row.names("lines").compactMap { Swift.UInt($0) }.map { Text.Line.Number($0) }
                    )
                )
            }
            try Census.Inventory.Tables.each(.failures, of: tables) { row throws(Census.Inventory.Error) in
                let package = try row.string("package")
                guard let index = Self.enclosing(package, in: repositories) else {
                    throw .orphan(row.table, row: row.index, package)
                }
                revisions[index].failures.append(.init(package: .init(package), reason: try row.string("reason")))
            }
            var resolved: [Census.Reference.Resolved] = []
            try Census.Inventory.Tables.each(.resolvedReferences, of: tables) { row throws(Census.Inventory.Error) in
                let (package, _) = try home(row)
                resolved.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        from: try row.declared("from"),
                        member: try row.string("member"),
                        position: try row.word("position"),
                        type: try row.declared("type_path"),
                        declaring: .init(package: .init(try row.string("type_package")), target: .init(try row.string("type_target"))),
                        isAmbiguous: try row.bool("ambiguous"),
                        count: try row.cardinal("count")
                    )
                )
            }
            var unresolved: [Census.Reference.Unresolved] = []
            try Census.Inventory.Tables.each(.unresolvedReferences, of: tables) { row throws(Census.Inventory.Error) in
                let (package, _) = try home(row)
                unresolved.append(
                    .init(
                        package: package,
                        target: .init(try row.string("target")),
                        written: .init(written: try row.string("written")),
                        count: try row.cardinal("count")
                    )
                )
            }
            self.init(name: name, at: at, revisions: revisions, resolved: resolved, unresolved: unresolved)
        }

        static func path(of row: Census.Inventory.Row) throws(Census.Inventory.Error) -> Census.Declaration.Path {
            let (path, name) = (try row.string("path"), try row.string("name"))
            if path == name { return .init([name]) }
            guard path.hasSuffix("." + name) else { throw .column(row.table, row: row.index, "name") }
            return .init(Census.Declaration.Path(dotted: path.dropLast(name.count + 1)).components + [name])
        }

        static func kind(of row: Census.Inventory.Row) throws(Census.Inventory.Error) -> Package::Package.Manifest.Product.Kind {
            let (kind, library) = (try row.string("kind"), try row.string("library_type"))
            switch kind {
            case "library": return .library(try row.word("library_type"))
            case "executable" where library.isEmpty: return .executable
            case "plugin" where library.isEmpty: return .plugin
            case "executable", "plugin": throw .column(row.table, row: row.index, "library_type")
            default: throw .column(row.table, row: row.index, "kind")
            }
        }

        static func enclosing(_ package: Swift.String, in repositories: [Swift.String: Int]) -> Int? {
            var best: (length: Int, index: Int)?
            for (path, index) in repositories where package == path || package.hasPrefix(path + "/") {
                if best.map({ path.count > $0.length }) ?? true { best = (path.count, index) }
            }
            return best?.index
        }
    }
#endif
