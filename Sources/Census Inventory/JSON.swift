#if Inventory
    public import Census
    public import GitHub
    import IETF_RFC_3339
    public import JSON
    import Cardinal
    import Git
    public import Path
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
                ("class", statement.class.map { .init(word: $0) } ?? .absent),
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
            if let tagged = statement.tagged { fields.append(("tagged", .list(tagged))) }
            if placement.visibility != .public, !statement.names.isEmpty { fields.append(("names", .list(statement.names))) }
            if let depth = placement.depth { fields.append(("depth", .number(Int(clamping: depth)))) }
            if let id = placement.id { fields.append(("id", .number(id))) }
            var members = fields.map { column, field in (column, field.json) }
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
            let outcomes = work.outcomes
            let jobs = work.jobs.map(JSON.init(job:))
            let parts: [JSON] = (work.plan["parts"].array ?? []).map { part in
                let id = Swift.String(part["id"])
                var row: [(Swift.String, JSON)] = [
                    ("id", part["id"]),
                    ("tested", .number(part["tested"].array?.count ?? 0)),
                    ("members", .number(part["members"].array?.count ?? 0)),
                    ("files", part["files"]),
                ]
                if let timing = work.timings.first(where: { Swift.String($0["part"]) == id }) {
                    row = Self.merged(row, timing.object?.map { ($0.key, $0.value) } ?? [])
                }
                let job = jobs.first { Swift.String($0["part"]) == id }
                row = Self.merged(row, ["queued", "started", "completed", "conclusion"].map { ($0, job?[$0] ?? .null) })
                return .object(row.filter { $0.0 != "part" })
            }
            var counts: [Swift.String: Swift.Int] = [:]
            for outcome in outcomes { counts[Swift.String(outcome["state"]), default: 0] += 1 }
            func first(_ key: Swift.String) -> Swift.String {
                work.toolchains.lazy.map { Swift.String($0[key]) }.first { !$0.isEmpty } ?? ""
            }
            self = .object([
                ("platform", .string(work.platform)),
                ("run", .string(work.run)),
                ("started", .string(work.started)),
                ("finished", .string(work.finished)),
                ("partial", .bool(work.partial)),
                ("scope", .string(work.scope)),
                ("tested", .array(work.tested.map(JSON.string))),
                ("rule", .string(work.rule)),
                ("swift", .string(first("swift"))),
                ("image", .string(first("image"))),
                ("jobs", .array(jobs)),
                ("counts", .object(counts.keys.sorted().map { ($0, .number(counts[$0] ?? 0)) })),
                ("heads", .object(work.heads.map { ("\(Swift.String($0["owner"]))/\(Swift.String($0["name"]))", $0["sha"]) })),
                ("parts", .array(parts)),
                ("results", .array(outcomes)),
                ("lint", .init(lint: work.lint)),
                ("allocations", .array(work.allocations.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("validate", .array(work.validate.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("hops", .array(work.hops.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("hidden", .array(work.hidden.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("readme", .array(work.readme.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("interface", .array(work.interface.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("coverage", .array(work.coverage.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("conformances", .array(work.conformances.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("settings", .array(work.settings.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                ("measures", .array(work.measures.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
                (
                    "expectations",
                    .array(
                        work.expectations.sorted {
                            [Swift.String($0["name"]), Swift.String($0["commit"]), Swift.String($0["file"]), Swift.String($0["line"])]
                                .lexicographicallyPrecedes([Swift.String($1["name"]), Swift.String($1["commit"]), Swift.String($1["file"]), Swift.String($1["line"])])
                        }
                    )
                ),
            ])
        }

        public init(job: GitHub.Workflow.Run.Job) {
            self = .object([
                ("name", .string(job.name)),
                ("queued", job.queued.map { .string($0.description) } ?? .null),
                ("started", job.started.map { .string($0.description) } ?? .null),
                ("completed", job.completed.map { .string($0.description) } ?? .null),
                ("conclusion", job.conclusion.map { .string(Self.word(of: $0)) } ?? .null),
                ("runner", job.runner.map(JSON.string) ?? .null),
                ("part", Self.part(of: job.name).map(JSON.string) ?? .null),
            ])
        }

        static func word(of conclusion: GitHub.Workflow.Run.Job.Conclusion) -> Swift.String {
            switch conclusion {
            case .success: "success"
            case .failure: "failure"
            case .cancelled: "cancelled"
            case .skipped: "skipped"
            case .neutral: "neutral"
            case .timedOut: "timed_out"
            case .actionRequired: "action_required"
            }
        }

        public init(lint results: [JSON]) {
            var findings = 0
            for result in results {
                for (_, count) in result["findings"].object ?? [] { findings += Swift.Int(count) ?? 0 }
            }
            self = .object([
                ("repositories", .number(results.count)),
                ("measured", .number(results.count { Swift.Bool($0["measured"]) == true })),
                ("findings", .number(findings)),
                ("package_failed", .number(results.count { Swift.Int($0["package_status"]) != 0 })),
                ("results", .array(results.sorted { Swift.String($0["name"]) < Swift.String($1["name"]) })),
            ])
        }

        public init(state: JSON, after work: Census.Sweep.Work, record file: Path::Path) {
            guard !work.probe else {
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
                .filter { Swift.String($0["state"]) == "green" }
                .map { (Swift.String($0["name"]), .object([("sha", $0["sha"]), ("run", .string(work.run))])) }
            members = Self.merged(members, [("green", .object(Self.merged(Self.members(members, "green"), green)))])
            if !work.lint.isEmpty {
                let reading = work.lintID.isEmpty ? work.rule : work.lintID
                let linted: [(Swift.String, JSON)] = work.lint.map {
                    (Swift.String($0["name"]), .string("\(Swift.String($0["sha"])) \(reading)"))
                }
                members = Self.merged(members, [("lint", .object(Self.merged(Self.members(members, "lint"), linted)))])
            }
            let counted: [(Swift.String, JSON)] = work.hops
                .filter { Swift.String($0["state"]) == "green" && !Swift.String($0["key"]).isEmpty }
                .map { (Swift.String($0["name"]), $0["key"]) }
            if !counted.isEmpty {
                members = Self.merged(members, [("hops", .object(Self.merged(Self.members(members, "hops"), counted)))])
            }
            let read: [(Swift.String, JSON)] = work.hidden
                .filter { Swift.String($0["state"]) == "green" && !Swift.String($0["key"]).isEmpty }
                .map { (Swift.String($0["name"]), $0["key"]) }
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

        static func part(of name: Swift.String) -> Swift.String? {
            guard name.hasSuffix(")"), let open = name.lastIndex(of: "(") else { return nil }
            let part = name[name.index(after: open)..<name.index(before: name.endIndex)]
            guard !part.isEmpty, !part.contains(","), !part.contains("("), !part.contains(")") else { return nil }
            return Swift.String(part)
        }
    }

#endif
