#if SQL
    public import Census
    import Git
    import Package
    import Package_Manager_Model
    import Tagged

    extension Census.Usage.Facts {
        public init(
            targets: [Census.Usage.Row.Target],
            declarations: [Census.Usage.Row.Declaration],
            members: [Census.Usage.Row.Member],
            extensions: [Census.Usage.Row.Extension],
            uses: [Census.Usage.Row.Name],
            calls: [Census.Usage.Row.Name],
            references: [Census.Usage.Row.Reference],
            mentions: [Census.Usage.Row.Mention]
        ) {
            var lists: [String: [String]] = [:]
            func strings(_ text: String) -> [String] {
                if let known = lists[text] { return known }
                let read = Census.Stored.strings(text)
                lists[text] = read
                return read
            }
            func path(_ text: String) -> Census.Declaration.Path { .init(strings(text)) }
            func target(_ package: String, _ name: String) -> Census.Revision.Exposed { .init(package: .init(package), target: .init(name)) }
            func name(_ row: Census.Usage.Row.Name) -> Name { .init(target: target(row.package, row.target), name: row.name) }
            self.init(
                targets: targets.compactMap { row in
                    Package::Package.Manifest.Target.Kind(rawValue: row.kind).map { .init(id: target(row.package, row.name), kind: $0) }
                },
                declarations: declarations.compactMap { row in
                    guard let kind = Census.Declaration.Kind(rawValue: row.kind), let access = Census.Access(rawValue: row.access),
                        let file = Git.Path(rawValue: row.file)
                    else { return nil }
                    return .init(
                        target: target(row.package, row.target),
                        path: path(row.path),
                        kind: kind,
                        access: access,
                        associated: strings(row.associated),
                        inherits: strings(row.inherits),
                        file: file,
                        line: row.line
                    )
                },
                members: members.compactMap { row in
                    guard let kind = Census.Member.Kind(rawValue: row.kind), let access = Census.Access(rawValue: row.access),
                        let file = Git.Path(rawValue: row.file)
                    else { return nil }
                    return .init(
                        target: target(row.package, row.target),
                        owner: path(row.owner),
                        kind: kind,
                        name: row.name,
                        access: access,
                        isStatic: row.isStatic,
                        isStored: row.isStored,
                        passes: row.passes,
                        file: file,
                        line: row.line
                    )
                },
                extensions: extensions.map { .init(target: target($0.package, $0.target), extended: path($0.extended), conformances: strings($0.conformances)) },
                uses: uses.map(name),
                calls: calls.map(name),
                references: references.map {
                    .init(
                        target: target($0.package, $0.target),
                        from: path($0.from),
                        type: path($0.type),
                        declaring: target($0.declaringPackage, $0.declaringTarget)
                    )
                },
                mentions: mentions.map { .init(target: target($0.package, $0.target), from: path($0.from), chain: path($0.chain)) }
            )
        }
    }
#endif
