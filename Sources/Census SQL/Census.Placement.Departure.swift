#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Time

    extension Census.Placement {
        @Table("placementDepartures")
        public struct Departure: SQL::SQL.Table, Equatable, Sendable {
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
            public let gone: Time.Instant
            public let reason: String?

            public init(_ row: Census.Placement.Record, gone: Time.Instant, reason: Census.Placement.Exit? = nil) {
                owner = row.owner
                name = row.name
                visibility = row.visibility
                archived = row.archived
                description = row.description
                `class` = row.class
                governs = row.governs
                readme = row.readme
                vendor = row.vendor
                clash = row.clash
                platforms = row.platforms
                embeddedTarget = row.embeddedTarget
                upstream = row.upstream
                matches = row.matches
                baseline = row.baseline
                baselines = row.baselines
                ci = row.ci
                role = row.role
                latest = row.latest
                organization = row.organization
                layer = row.layer
                tests = row.tests
                passing = row.passing
                differences = row.differences
                tagged = row.tagged
                exceptions = row.exceptions
                names = row.names
                former = row.former
                later = row.later
                id = row.id
                at = row.at
                self.gone = gone
                self.reason = reason?.rawValue
            }
        }
    }

    extension Census.Placement.Record {
        public init(_ departure: Census.Placement.Departure) {
            owner = departure.owner
            name = departure.name
            visibility = departure.visibility
            archived = departure.archived
            description = departure.description
            `class` = departure.class
            governs = departure.governs
            readme = departure.readme
            vendor = departure.vendor
            clash = departure.clash
            platforms = departure.platforms
            embeddedTarget = departure.embeddedTarget
            upstream = departure.upstream
            matches = departure.matches
            baseline = departure.baseline
            baselines = departure.baselines
            ci = departure.ci
            role = departure.role
            latest = departure.latest
            organization = departure.organization
            layer = departure.layer
            tests = departure.tests
            passing = departure.passing
            differences = departure.differences
            tagged = departure.tagged
            exceptions = departure.exceptions
            names = departure.names
            former = departure.former
            later = departure.later
            id = departure.id
            at = departure.at
        }
    }

    extension Census.Placement.Departure {
        public static var removal: SQL::SQL.DeleteOf<Self> {
            Self.delete()
        }
    }
#endif
