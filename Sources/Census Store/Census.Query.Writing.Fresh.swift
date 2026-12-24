#if Store
    import Cardinal
    import Census
    import Census_Rules
    import Census_SQL
    import Git
    import Tagged

    extension Census.Query.Writing {
        struct Fresh {
            let facts: Census.Revision.Facts
            let revision: Census.Revision.ID
            let stands: Swift.Bool
            let waits: Swift.Bool
        }
    }

    extension [Census.Target.Record] {
        init(_ fresh: Census.Query.Writing.Fresh) {
            let facts = fresh.facts
            let exposed = facts.exposed
            var members: [Census.Revision.Exposed: UInt] = [:]
            for member in facts.members where member.access == .public {
                members[.init(package: member.package, target: member.target), default: 0] += 1
            }
            self = facts.targets.map {
                let key = Census.Revision.Exposed(package: $0.package, target: $0.name)
                return .init($0, revision: fresh.revision, exposed: exposed.contains(key), members: Cardinal(members[key] ?? 0))
            }
        }
    }

    extension [Census.Declaration.Record] {
        init(_ fresh: Census.Query.Writing.Fresh) {
            let facts = fresh.facts
            var owned: [Census.Revision.Owner: [Census.Member]] = [:]
            for member in facts.members {
                owned[.init(package: member.package, target: member.target, path: member.owner), default: []].append(member)
            }
            self = facts.declarations
                .filter { $0.access == .public }
                .map {
                    let key = Census.Revision.Owner(package: $0.package, target: $0.target, path: $0.path)
                    let members = owned[key] ?? []
                    return .init(
                        $0,
                        revision: fresh.revision,
                        repository: facts.revision.repository.id,
                        shape: Census.Shape.text(of: $0, members: members),
                        layout: $0.hasLayout ? $0.layout(of: members) : ""
                    )
                }
        }
    }

    extension Census.Query.Tracking.Revision {
        init?(_ fresh: Census.Query.Writing.Fresh, declaring declared: [Census.Declaration.Record]) {
            let facts = fresh.facts
            guard !facts.revision.dirty, fresh.stands else { return nil }
            self.init(
                repository: facts.revision.repository.id,
                head: Census.Revision.Record(facts, id: fresh.revision).head,
                declarations: declared.filter(\.hasLayout),
                failed: Swift.Set(facts.failures.map(\.package.underlying))
            )
        }
    }
#endif
