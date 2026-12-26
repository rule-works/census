#if Inventory
    public import Census
    import GitHub_API
    import IETF_RFC_3339
    public import JSON
    import Cardinal
    import Git
    public import Path
    import Sweep
    import Tagged
    import Text
    import Time

    extension JSON {
        public init(placement: [Census.Placement]) {
            var owners: [Swift.String] = []
            for placement in placement where !owners.contains(placement.repository.owner.underlying.lowercased()) {
                owners.append(placement.repository.owner.underlying.lowercased())
            }
            self = .object([("owners", .array(owners.map(JSON.string))), ("placement", .array(placement.map(JSON.init)))])
        }

        public init(roles: [Census.Role]) {
            self = .object([("roles", .array(roles.map(JSON.init)))])
        }

        public init(_ role: Census.Role) {
            self = .object([
                ("role", .string(role.name)),
                ("stated", role.stated.map(JSON.string) ?? .null),
                ("holder", .string(role.holder.underlying)),
                ("class", .string(role.class.rawValue)),
                ("description", role.description.map(JSON.string) ?? .null),
                (
                    "others",
                    .array(
                        role.others.map { other in
                            JSON.object([
                                ("repository", .string(other.repository.underlying)), ("path", .string(other.path.description)),
                                ("kind", .string(other.kind.rawValue)),
                            ])
                        }
                    )
                ),
            ])
        }

        public init(_ placement: Census.Placement) {
            let statement = placement.statement
            var fields: [(Swift.String, Census.Inventory.Field)] = [
                ("repository", .text(placement.repository.description)),
                ("owner", .text(placement.repository.owner.underlying)),
                ("visibility", .init(word: placement.visibility)),
                ("archived", .flag(placement.archived)),
                ("class", placement.class.map { .init(word: $0) } ?? .absent),
            ]
            if let description = placement.description { fields.append(("description", .text(description))) }
            if let governs = statement.governs { fields.append(("governs", .flag(governs))) }
            if let readme = statement.readme { fields.append(("readme", .text(readme))) }
            if let vendor = statement.vendor { fields.append(("vendor", .text(vendor))) }
            if let clash = statement.clash { fields.append(("clash", .text(clash))) }
            if !statement.platforms.isEmpty { fields.append(("platforms", .list(statement.platforms))) }
            if let target = statement.embeddedTarget { fields.append(("embedded-target", .text(target))) }
            if let upstream = statement.upstream { fields.append(("upstream", .text(upstream))) }
            if let matches = statement.matches { fields.append(("matches", .text(matches))) }
            if let baseline = statement.baseline { fields.append(("baseline", .text(baseline.rawValue))) }
            if let ci = statement.ci { fields.append(("ci", .text(ci))) }
            if let role = statement.role { fields.append(("role", .text(role))) }
            if let latest = statement.latest { fields.append(("latest", .text(latest))) }
            if let organization = statement.organization { fields.append(("organization", .text(organization))) }
            if let layer = statement.layer {
                fields.append(("platform", .flag(true)))
                fields.append(("layer", .init(word: layer)))
            }
            if let proof = statement.proof {
                fields.append(("upstream-tests", .number(Int(clamping: proof.tests))))
                fields.append(("upstream-passing", .number(Int(clamping: proof.passing))))
            }
            if let differences = statement.differences { fields.append(("differences", .list(differences))) }
            if !statement.fallbacks.isEmpty { fields.append(("fallbacks", .list(statement.fallbacks))) }
            if let tagged = statement.tagged { fields.append(("tagged", .list(tagged))) }
            if placement.visibility != .public, !statement.names.isEmpty { fields.append(("names", .list(statement.names))) }
            if let depth = placement.depth { fields.append(("depth", .number(Int(clamping: depth)))) }
            if let id = placement.id { fields.append(("id", .number(id))) }
            var members = fields.map { column, field in (column, field.json) }
            if !statement.baselines.isEmpty { members.append(("baselines", .array(statement.baselines.map(\.json)))) }
            if !statement.later.isEmpty { members.append(("later", .array(statement.later.map(\.json)))) }
            if !statement.exceptions.isEmpty { members.append(("exceptions", .array(statement.exceptions.map(JSON.init)))) }
            self = .object(members)
        }

        public init(_ exception: Census.Exception) {
            self = .object([
                ("kind", .string(exception.kind.rawValue)),
                ("issue", .string(exception.issue.description)),
                ("who", .string(exception.who)),
                ("at", exception.at.map { .number(Int(clamping: $0.seconds)) } ?? .null),
            ])
        }

        public init(_ listing: Census.Placement.Listing) {
            self = .object([
                ("owners", .array(listing.owners.map { .string($0.underlying) })),
                ("at", .number(Int(clamping: listing.at.seconds))),
                ("complete", .bool(listing.complete)),
                ("public", .bool(listing.public)),
                ("gone", .array(listing.gone.map { .string($0.underlying) })),
                ("unread", .array(listing.unread.map { .string($0.underlying) })),
                ("placements", .array(listing.placements.map(JSON.init))),
            ])
        }

        public init(_ ingestion: Census.Run.Ingestion) {
            self.init([
                ("run", .number(ingestion.run.underlying)),
                ("stored", .number(Int(clamping: ingestion.stored))),
                ("known", .number(Int(clamping: ingestion.known))),
            ])
        }

        public init(_ tally: Census.Tally) {
            self.init([
                ("repositoryRevisions", .number(Int(clamping: tally.revisions))),
                ("packages", .number(Int(clamping: tally.packages))),
                ("packageDependencies", .number(Int(clamping: tally.dependencies))),
                ("products", .number(Int(clamping: tally.products))),
                ("targets", .number(Int(clamping: tally.targets))),
                ("declarations", .number(Int(clamping: tally.declarations))),
                ("packageTraits", .number(Int(clamping: tally.traits))),
                ("targetDependencies", .number(Int(clamping: tally.requirements))),
                ("imports", .number(Int(clamping: tally.imports))),
                ("failures", .number(Int(clamping: tally.failures))),
            ])
        }
    }

    extension JSON {
        public init(record work: Census.Sweep.Work) {
            self = Sweep::Sweep.Record(work).json
        }

        public init(state: JSON, after work: Census.Sweep.Work, record file: Path::Path) {
            guard !work.aside else {
                self = state
                return
            }
            var members = state.object?.map { ($0.key, $0.value) } ?? [("heads", .object([])), ("green", .object([]))]
            if !work.partial {
                members = Self.merged(
                    members,
                    [
                        ("heads", .object(work.heads.map { (Swift.String($0["name"]), $0["sha"]) })),
                        ("started", .string(work.started)),
                    ]
                )
            }
            members = Self.merged(members, [("record", .string(file.string))])
            let green: [(Swift.String, JSON)] = work.outcomes
                .filter { $0.state == .green }
                .map { ($0.name, .object([("sha", $0.sha?.json ?? .null), ("run", .string(work.run))])) }
            members = Self.merged(members, [("green", .object(Self.merged(Self.members(members, "green"), green)))])
            if !work.lint.isEmpty {
                let reading = work.lintID.isEmpty ? work.rule : work.lintID
                let linted: [(Swift.String, JSON)] = work.lint.map { ($0.name, .string("\($0.sha) \(reading)")) }
                members = Self.merged(members, [("lint", .object(Self.merged(Self.members(members, "lint"), linted)))])
            }
            let counted: [(Swift.String, JSON)] = work.hops
                .filter { $0.check.state == .green && !$0.key.isEmpty }
                .map { ($0.check.name, .string($0.key)) }
            if !counted.isEmpty {
                members = Self.merged(members, [("hops", .object(Self.merged(Self.members(members, "hops"), counted)))])
            }
            let read: [(Swift.String, JSON)] = work.hidden
                .filter { $0.check.state == .green && !$0.key.isEmpty }
                .map { ($0.check.name, .string($0.key)) }
            if !read.isEmpty {
                members = Self.merged(members, [("hidden", .object(Self.merged(Self.members(members, "hidden"), read)))])
            }
            self = .object(members)
        }

        static func merged(_ object: [(Swift.String, JSON)], _ members: [(Swift.String, JSON)]) -> [(Swift.String, JSON)] {
            var result = object
            for (key, value) in members {
                if let index = result.firstIndex(where: { $0.0 == key }) {
                    result[index].1 = value
                } else {
                    result.append((key, value))
                }
            }
            return result
        }

        static func members(_ members: [(Swift.String, JSON)], _ key: Swift.String) -> [(Swift.String, JSON)] {
            members.first { $0.0 == key }?.1.object?.map { ($0.key, $0.value) } ?? []
        }
    }

#endif
