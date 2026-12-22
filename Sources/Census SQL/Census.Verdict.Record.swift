#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Verdict {
        @Table("verdicts")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let report: String
            public let key: String
            public let verdict: String
            public let job: Int?
            public let reason: String
            public let at: Time.Instant
            public let destination: String?
            public let issue: String?
            public let who: String?

            public init(_ verdict: Census.Verdict, at: Time.Instant) {
                report = verdict.report.rawValue
                key = verdict.key
                self.verdict = verdict.judgement.rawValue
                job = verdict.job?.underlying
                reason = verdict.reason
                self.at = at
                destination = verdict.destination?.underlying
                issue = verdict.issue?.description
                who = verdict.who
            }
        }
    }

    extension Census.Verdict {
        public init?(_ record: Record) {
            guard let report = Report(rawValue: record.report), let judgement = Judgement(rawValue: record.verdict) else { return nil }
            self.init(
                report: report,
                key: record.key,
                judgement: judgement,
                job: record.job.map { Census.Verdict.Job($0) },
                destination: record.destination.map { Census.Package.ID($0) },
                issue: record.issue.flatMap(Census.Exception.Issue.init),
                who: record.who,
                reason: record.reason
            )
        }
    }

    extension Census.Verdict.Record {
        public static func removal(of verdict: Census.Verdict) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.report.eq(verdict.report.rawValue) && $0.key.eq(verdict.key) }.delete()
        }
    }
#endif
