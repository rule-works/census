#if Rules
    import Census
    import Census_SQL
    import ISO_9075_Call_Level_Interface
    import SQL
    import Tagged

    extension Census.Query {
        struct Remedying: Sendable {
            let run: Census.Run.ID
            let packages: [Census.Package.ID]
            let lower: Census.Passage.Lower

            init(of run: Census.Run.ID, holding packages: [Census.Package.ID], over lower: Census.Passage.Lower) {
                self.run = run
                self.packages = packages
                self.lower = lower
            }
        }
    }

    extension Census.Query.Remedying: SQL::SQL.Transaction {
        func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Finding.Remedies {
            let named = Swift.Set(packages.map(\.underlying)).sorted()
            let revisions = Census.Run.Member.revisions(in: run)
            var members = try Census.Member.Record.where { $0.revision.in(revisions) && $0.package.in(named) }
                .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
            var declarations = try Census.Declaration.Written.where { $0.revision.in(revisions) && $0.package.in(named) }
                .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
            let extensions = try Census.Extension.Record.where { $0.revision.in(revisions) && $0.package.in(named) }
                .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
            let kind = Census.Declaration.Kind.protocol.rawValue
            let outside = try Census.Declaration.Written.where { $0.revision.in(revisions) && $0.kind.eq(kind) && !$0.package.in(named) }
                .fetch.all(connection, maximum: Census.Bound.run)
            declarations += outside.compactMap(\.fact)
            if !outside.isEmpty {
                let owners = Swift.Set(outside.map(\.path)).sorted()
                let holders = Swift.Set(outside.map(\.package)).sorted()
                members += try Census.Member.Record.where { $0.revision.in(revisions) && $0.package.in(holders) && $0.owner.in(owners) }
                    .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
            }
            let taken = lower.taken
            let untaken = named.filter { !taken.contains(.init($0)) }
            let digests = Census.Copy.Record.where { $0.revision.in(revisions) && $0.package.in(untaken) }.select { $0.digest }
            let copies = try Census.Copy.Record.where { $0.revision.in(revisions) && $0.digest.in(digests) }
                .fetch.all(connection, maximum: Census.Bound.run)
                .map {
                    Census.Copy(package: .init($0.package), target: .init($0.target), declaration: $0.declaration, digest: .init($0.digest))
                }
            return .init(lower: lower, members: members, declarations: declarations, extensions: extensions, copies: copies)
        }
    }
#endif
