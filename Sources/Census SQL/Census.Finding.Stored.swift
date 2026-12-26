#if SQL
    public import Census
    import JSON
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Finding {
        @Table("distinctFindings")
        public struct Stored: SQL::SQL.Table, Equatable, Sendable {
            public let id: Int
            public let rule: String
            public let package: String
            public let detail: String
            public let move: String?
            public let remedy: String?
            public let remedyNamed: String?

            public init(_ finding: Census.Finding, id: Int) {
                self.id = id
                self.rule = finding.rule.rawValue
                self.package = finding.package.underlying
                self.detail = finding.detail
                self.move = finding.move.map { $0.json.serialize() }
                self.remedy = finding.remedy?.kind.rawValue
                self.remedyNamed = finding.remedy?.named
            }
        }
    }

    extension Census.Finding {
        public init?(_ stored: Stored) {
            guard let rule = Census.Rule(rawValue: stored.rule) else { return nil }
            var remedy: Census.Finding.Remedy?
            if let kind = stored.remedy.flatMap(Census.Finding.Remedy.Kind.init(rawValue:)), let named = stored.remedyNamed {
                remedy = .init(kind: kind, named: named)
            }
            self.init(rule: rule, package: .init(stored.package), detail: stored.detail, remedy: remedy, move: stored.move.flatMap(Self.decoded))
        }
    }

    extension Census.Finding {
        static func decoded(_ text: String) -> Census.Finding.Move? {
            do throws(JSON.Error) {
                return try Census.Finding.Move(jsonString: text)
            } catch {
                return nil
            }
        }
    }

    extension Census.Finding.Stored {
        public var text: [String?] { [rule, package, detail, move, remedy, remedyNamed] }

        public static var latest: some SQL::SQL.Statement<Int?> {
            Self.select { $0.id.max() }
        }

        public static func of(_ run: Census.Run.ID) -> SQL::SQL.Select<Self, Self, Census.Finding.Found> {
            Self.join(Census.Finding.Found.all.of(run)) { stored, found in found.finding.eq(stored.id) }.select { stored, _ in stored }
        }

        public static func of(_ run: Census.Run.ID, rules: [Census.Rule]) -> SQL::SQL.Select<Self, Self, Census.Finding.Found> {
            let named = rules.map(\.rawValue)
            return Self.of(run).where { stored, _ in stored.rule.in(named) }
        }

        public static var unfound: SQL::SQL.DeleteOf<Self> {
            Self.where { stored in !Census.Finding.Found.where { $0.finding.eq(stored.id) }.exists() }.delete()
        }
    }
#endif
