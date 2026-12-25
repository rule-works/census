#if SQL
    import Cardinal
    public import Census
    import Git
    import GitHub_API
    import JSON
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Placement {
        @Table("placements")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let owner: String
            public let name: String
            public let visibility: String
            public let archived: Bool
            public let description: String?
            public let `class`: String?
            public let governs: Bool?
            public let readme: String?
            public let vendor: String?
            public let clash: String?
            public let platforms: String?
            public let embeddedTarget: String?
            public let upstream: String?
            public let matches: String?
            public let baseline: String?
            public let baselines: String?
            public let ci: String?
            public let role: String?
            public let latest: String?
            public let organization: String?
            public let layer: String?
            public let tests: Int?
            public let passing: Int?
            public let differences: String?
            public let tagged: String?
            public let exceptions: String?
            public let names: String?
            public let former: String?
            public let later: String?
            public let id: Int?
            public let at: Time.Instant

            public init(_ placement: Census.Placement, at: Time.Instant) {
                owner = placement.repository.owner.underlying.lowercased()
                name = placement.repository.name.underlying
                visibility = placement.visibility.rawValue
                archived = placement.archived
                description = placement.description
                let statement = placement.statement
                `class` = statement.class?.rawValue
                governs = statement.governs
                readme = statement.readme
                vendor = statement.vendor
                clash = statement.clash
                platforms = statement.platforms.isEmpty ? nil : statement.platforms.joined(separator: ",")
                embeddedTarget = statement.embeddedTarget
                upstream = statement.upstream
                matches = statement.matches
                baseline = statement.baseline?.rawValue
                baselines = statement.baselines.isEmpty ? nil : JSON.array(statement.baselines.map(\.json)).serialize()
                ci = statement.ci
                role = statement.role
                latest = statement.latest
                organization = statement.organization
                layer = statement.layer?.rawValue
                tests = statement.proof.map { Int(clamping: $0.tests) }
                passing = statement.proof.map { Int(clamping: $0.passing) }
                differences = statement.listed.map { JSON.array($0.map(JSON.string)).serialize() }
                tagged = statement.tagged.map { JSON.array($0.map(JSON.string)).serialize() }
                exceptions = statement.exceptions.isEmpty ? nil : JSON.array(statement.exceptions.map(JSON.init(stored:))).serialize()
                names = statement.names.isEmpty ? nil : JSON.array(statement.names.map(JSON.string)).serialize()
                former = statement.former.isEmpty ? nil : JSON.array(statement.former.map(JSON.string)).serialize()
                later = statement.later.isEmpty ? nil : JSON.array(statement.later.map(\.json)).serialize()
                id = placement.id
                self.at = at
            }
        }
    }

    extension Census.Placement {
        public init?(_ record: Record) {
            guard let visibility = GitHub.API.Repository.Visibility(rawValue: record.visibility) else { return nil }
            var stated: Census.Repository.Class?
            if let word = record.class {
                guard let named = Census.Repository.Class(rawValue: word) else { return nil }
                stated = named
            }
            var layer: Census.Repository.Layer?
            if let word = record.layer {
                guard let named = Census.Repository.Layer(rawValue: word) else { return nil }
                layer = named
            }
            guard let baselines = record.stated else { return nil }
            var proof: Census.Repository.Statement.Proof?
            if let tests = record.tests.flatMap(UInt.init(exactly:)), let passing = record.passing.flatMap(UInt.init(exactly:)) {
                proof = .init(tests: Cardinal(tests), passing: Cardinal(passing))
            }
            var differences: [String]?
            if let text = record.differences {
                do throws(JSON.Error) {
                    differences = try JSON.parse(text).array?.map { String($0) }
                } catch {
                    return nil
                }
            }
            var tagged: [String]?
            if let text = record.tagged {
                do throws(JSON.Error) {
                    tagged = try JSON.parse(text).array?.map { String($0) }
                } catch {
                    return nil
                }
            }
            var former: [String] = []
            if let text = record.former {
                do throws(JSON.Error) {
                    former = try JSON.parse(text).array?.map { String($0) } ?? []
                } catch {
                    return nil
                }
            }
            var names: [String] = []
            if let text = record.names {
                do throws(JSON.Error) {
                    names = try JSON.parse(text).array?.map { String($0) } ?? []
                } catch {
                    return nil
                }
            }
            var later: [Census.RFC.Answer] = []
            if let text = record.later {
                guard let listed = Census.Stored.answers(text) else { return nil }
                later = listed
            }
            var exceptions: [Census.Exception] = []
            if let text = record.exceptions {
                do throws(JSON.Error) {
                    for stored in try JSON.parse(text).array ?? [] {
                        guard let exception = Census.Exception(stored: stored) else { return nil }
                        exceptions.append(exception)
                    }
                } catch {
                    return nil
                }
            }
            self.init(
                repository: GitHub.API.Repository.Slug(owner: .init(record.owner), name: .init(record.name)),
                visibility: visibility,
                archived: record.archived,
                description: record.description,
                statement: .init(
                    class: stated,
                    governs: record.governs,
                    readme: record.readme,
                    vendor: record.vendor,
                    clash: record.clash,
                    platforms: record.platforms.map { $0.split(separator: ",").map(String.init) } ?? [],
                    embeddedTarget: record.embeddedTarget,
                    upstream: record.upstream,
                    matches: record.matches,
                    baselines: baselines,
                    ci: record.ci,
                    role: record.role,
                    latest: record.latest,
                    organization: record.organization,
                    layer: layer,
                    proof: proof,
                    differences: differences,
                    tagged: tagged,
                    names: names,
                    later: later,
                    exceptions: exceptions,
                    former: former
                ),
                id: record.id
            )
        }
    }

    extension JSON {
        init(stored exception: Census.Exception) {
            self = .object([
                ("kind", .string(exception.kind.rawValue)),
                ("issue", .string(exception.issue.description)),
                ("who", .string(exception.who)),
                ("at", exception.at.map { .number(Int(clamping: $0.seconds)) } ?? .null),
            ])
        }
    }

    extension Census.Exception {
        init?(stored json: JSON) {
            guard
                let kind = Census.Check.Kind(rawValue: String(json["kind"])),
                let issue = Census.Exception.Issue(String(json["issue"]))
            else { return nil }
            self.init(kind: kind, issue: issue, who: String(json["who"]), at: Int(json["at"]).map { Time.Instant(secondsSinceUnixEpoch: Int64($0)) })
        }
    }

    extension Census.Placement.Record {
        public func stating(_ other: Self) -> Self {
            guard let placement = Census.Placement(self), let stated = Census.Placement(other) else { return self }
            var statement = Census.Repository.Statement(stated.statement, changing: .init(stating: placement.statement))
            for name in placement.statement.former where !statement.former.contains(name) { statement.former.append(name) }
            return .init(
                Census.Placement(
                    repository: placement.repository,
                    visibility: placement.visibility,
                    archived: placement.archived,
                    description: placement.description,
                    statement: statement,
                    id: placement.id ?? stated.id
                ),
                at: at
            )
        }

        public func hidden(at instant: Time.Instant) -> Self {
            guard let placement = Census.Placement(self) else { return self }
            return .init(
                Census.Placement(
                    repository: placement.repository,
                    visibility: .private,
                    archived: placement.archived,
                    description: placement.description,
                    statement: placement.statement,
                    id: placement.id
                ),
                at: instant
            )
        }

        public func formerly(named name: String) -> Self {
            guard let placement = Census.Placement(self) else { return self }
            var statement = placement.statement
            for former in [name] + placement.statement.former where !statement.former.contains(former) { statement.former.append(former) }
            return .init(
                Census.Placement(
                    repository: placement.repository,
                    visibility: placement.visibility,
                    archived: placement.archived,
                    description: placement.description,
                    statement: statement,
                    id: placement.id
                ),
                at: at
            )
        }
    }

    extension Census.Placement.Record.Definition {
        func bases(_ head: some SQL::SQL.Query.Expression<String>) -> some SQL::SQL.Query.Expression<Bool> {
            let stated: some SQL::SQL.Query.Expression<String> = baselines ?? baseline ?? ""
            return stated.replace(head, "").neq(stated)
        }
    }

    extension SQL.Where where From == Census.Placement.Record {
        public func based(
            _ repository: some SQL::SQL.Query.Expression<String>,
            at head: some SQL::SQL.Query.Expression<String>
        ) -> Self {
            self.where { placement in
                let slug: some SQL::SQL.Query.Expression<String> = placement.owner + "/" + placement.name.lower()
                return slug.eq(repository) && placement.bases(head)
            }
        }

        public func compared(_ repository: String, at head: String) -> Self {
            self.where { placement in
                let slug: some SQL::SQL.Query.Expression<String> = placement.owner + "/" + placement.name.lower()
                return slug.eq(repository) && placement.baseline.eq(head)
            }
        }
    }

    extension Census.Placement.Record {
        public var stated: [Census.Repository.Statement.Baseline]? { Self.stated(baselines, or: baseline, of: matches) }

        public static func stated(_ text: String?, or commit: String?, of version: String?) -> [Census.Repository.Statement.Baseline]? {
            guard let text else {
                guard let commit else { return [] }
                return Git.Object.ID(rawValue: commit).map { [.init(version: version, commit: $0)] }
            }
            do throws(JSON.Error) {
                return try (try JSON.parse(text).array ?? []).map { row throws(JSON.Error) in try Census.Repository.Statement.Baseline(json: row) }
            } catch {
                return nil
            }
        }

        public static func baselines(of repositories: [String]) -> some SQL::SQL.Statement<(String, String?, String?, String?)> {
            Self.where { placement in
                let slug: some SQL::SQL.Query.Expression<String> = placement.owner + "/" + placement.name.lower()
                return (placement.baselines.isNot(nil) || placement.baseline.isNot(nil)) && slug.in(repositories)
            }
            .select { placement in
                let slug: some SQL::SQL.Query.Expression<String> = placement.owner + "/" + placement.name.lower()
                return (slug, placement.baselines, placement.baseline, placement.matches)
            }
        }
    }

    extension SQL.Where where From == Census.Placement.Record {
        public func measurable() -> Self {
            let shown = GitHub.API.Repository.Visibility.public.rawValue
            let fork = Census.Repository.Class.fork.rawValue
            return self.where { $0.class.is(fork) && ($0.baselines.isNot(nil) || $0.baseline.isNot(nil)) && !$0.archived && $0.visibility.eq(shown) }
        }
    }

    extension Census.Placement.Record {
        public static func of(owner: String?, name: String?) -> SQL::SQL.SelectOf<Self> {
            var found = Self.where { _ in true }
            if let owner { found = found.where { $0.owner.eq(owner) } }
            if let name { found = found.where { $0.name.lower().eq(name) } }
            return found.order { ($0.owner, $0.name.lower()) }
        }

        public static var latest: some SQL::SQL.Statement<Time.Instant?> {
            Self.select { $0.at.max() }
        }

        public static var removal: SQL::SQL.DeleteOf<Self> {
            Self.delete()
        }
    }

    extension Census.Placement.Record {
        public static var unnamed: some SQL::SQL.Statement<String> {
            let shown = GitHub.API.Repository.Visibility.public.rawValue
            return Self.where { $0.visibility.neq(shown) }
                .select { placement in (placement.owner + "/" + placement.name).lower() }
        }
    }
#endif
