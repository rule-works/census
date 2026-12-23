#if Rules
    import Census
    import Census_SQL
    import ISO_9075_Call_Level_Interface
    import SQL
    import Tagged

    extension Census.Query {
        struct Remedying: Sendable {

            let run: Census.Run.ID
            let copies: [Census.Copy.Place]
            let passages: [Census.Passage.Place]
            let lower: Census.Passage.Lower

            init(of run: Census.Run.ID, copies: [Census.Copy.Place], passages: [Census.Passage.Place], over lower: Census.Passage.Lower) {
                self.run = run
                self.copies = copies
                self.passages = passages
                self.lower = lower
            }
        }
    }

    extension Census.Query.Remedying: SQL::SQL.Transaction {
        func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Finding.Remedies {
            let held = copies.map(\.copy.package) + passages.map(\.passage.package)
            let named = Swift.Set(held.map(\.underlying)).sorted()
            let chunks = Swift.stride(from: 0, to: named.count, by: Self.together).map {
                Swift.Array(named[$0..<Swift.min($0 + Self.together, named.count)])
            }
            let revisions = Census.Run.Member.revisions(in: run)
            var facts = Census.Finding.Remedies.Facts(copies: copies, passages: passages)
            for chunk in chunks {
                facts.keep(
                    declarations: try Census.Declaration.Written.where { $0.revision.in(revisions) && $0.package.in(chunk) }
                        .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                )
                facts.keep(
                    extensions: try Census.Extension.Record.where { $0.revision.in(revisions) && $0.package.in(chunk) }
                        .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                )
            }
            let kind = Census.Declaration.Kind.protocol.rawValue
            let outside = try Census.Declaration.Written.where { $0.revision.in(revisions) && $0.kind.eq(kind) && !$0.package.in(named) }
                .fetch.all(connection, maximum: Census.Bound.run)
            facts.keep(declarations: outside.compactMap(\.fact))
            for chunk in chunks {
                facts.keep(
                    members: try Census.Member.Record.where { $0.revision.in(revisions) && $0.package.in(chunk) }
                        .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                )
            }
            if !outside.isEmpty {
                let owners = Swift.Set(outside.map(\.path)).sorted()
                let holders = Swift.Set(outside.map(\.package)).sorted()
                facts.keep(
                    members: try Census.Member.Record.where { $0.revision.in(revisions) && $0.package.in(holders) && $0.owner.in(owners) }
                        .fetch.all(connection, maximum: Census.Bound.run).compactMap(\.fact)
                )
            }
            let taken = lower.taken
            let untaken = named.filter { !taken.contains(.init($0)) }
            let digests = Census.Copy.Record.where { $0.revision.in(revisions) && $0.package.in(untaken) }.select { $0.digest }
            let bodies = try Census.Copy.Record.where { $0.revision.in(revisions) && $0.digest.in(digests) }
                .fetch.all(connection, maximum: Census.Bound.run)
                .map(\.fact)
            return .init(lower: lower, members: facts.members, declarations: facts.declarations, extensions: facts.extensions, copies: bodies)
        }
    }

    extension Census.Query.Remedying {
        static let together = 16
    }
#endif
