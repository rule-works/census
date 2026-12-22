#if Rules
    public import Census
    import Census_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Judged: Sendable {
            public let findings: [Census.Finding]

            public init(_ findings: [Census.Finding]) {
                self.findings = findings
            }
        }
    }

    extension Census.Query.Judged: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> Census.Judged {
            Census.Judged(findings, by: try Census.Query.Verdicts().run(connection), open: try Census.Query.Opened().run(connection))
        }
    }
#endif
