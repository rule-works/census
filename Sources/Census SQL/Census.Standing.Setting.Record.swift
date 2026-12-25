#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Standing.Setting {
        @Table("standingSettings")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let kind: String
            public let compiler: String
            public let machine: String
            public let judge: String
            public let outside: String
            public let apart: String
            public let run: String
            public let at: Time.Instant

            public init(_ setting: Census.Standing.Setting) {
                func text(_ pins: [String: String]) -> String { pins.map { "\($0.key)@\($0.value)" }.sorted().joined(separator: " ") }
                kind = setting.kind.rawValue
                compiler = setting.compiler
                machine = setting.machine
                judge = setting.check
                outside = text(setting.outside)
                apart = setting.apart.map { "\($0.key.underlying) \(text($0.value))" }.sorted().joined(separator: "\n")
                run = setting.run
                at = setting.at
            }
        }
    }

    extension Census.Standing.Setting {
        public init?(_ record: Record) {
            guard let kind = Census.Check.Kind(rawValue: record.kind) else { return nil }
            var apart: [Census.Repository.ID: [String: String]] = [:]
            for line in record.apart.split(separator: "\n") {
                guard let repository = line.split(separator: " ").first else { continue }
                apart[.init(String(repository))] = Self.pins(line.dropFirst(repository.count))
            }
            self.init(
                kind: kind,
                compiler: record.compiler,
                machine: record.machine,
                check: record.judge,
                outside: Self.pins(record.outside),
                apart: apart,
                run: record.run,
                at: record.at
            )
        }
    }

    extension Census.Standing.Setting.Record {
        public static func upsertion(_ rows: [Self]) -> SQL::SQL.Insert<Self, ()> {
            Self.insert(
                values: { rows },
                existing: { $0.kind },
                where: { _ in return [] },
                doUpdate: { row, excluded in
                    row.compiler = excluded.compiler
                    row.machine = excluded.machine
                    row.judge = excluded.judge
                    row.outside = excluded.outside
                    row.apart = excluded.apart
                    row.run = excluded.run
                    row.at = excluded.at
                },
                where: { row, excluded in row.at.lte(excluded.at) }
            )
        }
    }
#endif
