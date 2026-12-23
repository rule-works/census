#if SQL
    public import Census
    import JSON
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Finding {
        @Table("runFindings")
        public struct Stored: SQL::SQL.Table, Equatable, Sendable {
            public let run: Int
            public let rule: String
            public let package: String
            public let detail: String
            public let move: String?
            public let remedy: String?
            public let remedyNamed: String?

            public init(_ finding: Census.Finding, run: Census.Run.ID) {
                self.run = run.underlying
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
        public static func of(_ run: Census.Run.ID) -> SQL::SQL.Where<Self> {
            Self.where { $0.run.eq(run.underlying) }
        }

        public static func of(_ run: Census.Run.ID, rules: [Census.Rule]) -> SQL::SQL.Where<Self> {
            let named = rules.map(\.rawValue)
            return Self.where { $0.run.eq(run.underlying) && $0.rule.in(named) }
        }

        public static func removal(of run: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.run.eq(run.underlying) }.delete()
        }

        public static func removal(before oldest: Census.Run.ID) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.run < oldest.underlying }.delete()
        }

        public static var removal: SQL::SQL.DeleteOf<Self> {
            Self.delete()
        }
    }
#endif
