#if SQL
    public import Cardinal
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Lint.Sites.Kept {
        @Selection
        @Mapped(Census.Lint.Sites.Kept.self)
        public struct Record: Equatable, Sendable {
            public let tool: String
            public let rule: String
            public let severity: String
            @Convert(Census.Stored.cardinal) public let findings: Int
            @Convert(Census.Stored.cardinal) public let kept: Int
        }
    }

    extension Census.Lint.Sites.Kept {
        public static func statement(repository: String, tool: String?, rule: String?) -> SQL.Expression<Record> {
            let severities = [Census.Lint.Severity.error.rawValue, Census.Lint.Severity.warning.rawValue]
            let sites = Census.Lint.Site.Record.of(repository: repository, tool: tool, rule: rule)
            let counted = Census.Lint.Count.Record
                .where { $0.repository.eq(repository) && $0.severity.in(severities) }
                .where { if let tool { $0.tool.eq(tool) } }
                .where { if let rule { $0.rule.eq(rule) } }
            return SQL.Expression(
                SQL::SQL.With {
                    sites
                        .group { ($0.tool, $0.rule, $0.severity) }
                        .select { Census.Lint.Sites.Tally.Columns(tool: $0.tool, rule: $0.rule, severity: $0.severity, kept: $0.line.count()) }
                } query: {
                    counted
                        .join(left: Census.Lint.Sites.Tally.all) { c, t in
                            let kind: some SQL::SQL.Query.Expression<Bool> = t.tool.eq(c.tool) && t.rule.eq(c.rule)
                            return kind && t.severity.eq(c.severity)
                        }
                        .order { c, _ in (c.tool, c.rule, c.severity) }
                        .select { c, t in
                            let kept: some SQL::SQL.Query.Expression<Swift.Int> = t.kept ?? 0
                            return Record.Columns(tool: c.tool, rule: c.rule, severity: c.severity, findings: c.findings, kept: kept)
                        }
                }
            )
        }
    }
#endif
