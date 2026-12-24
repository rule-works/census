#if Store && Rules
    public import Cardinal
    public import Census
    public import Git
    import Tagged
    import Time

    extension Census.Sweep {
        public static func invented(
            _ kind: Census.Check.Kind = .linux,
            at seconds: Int64,
            checks: [(Census.Repository.ID, Git.Object.ID, Census.Check.State)],
            lint: [(Census.Repository.ID, Git.Object.ID, Census.Lint.Tool, Cardinal)] = []
        ) -> Self {
            let at = Time.Instant(secondsSinceUnixEpoch: seconds)
            let run = "https://invented.example/runs/\(seconds)"
            return .init(
                kind: kind,
                run: run,
                at: at,
                results: checks.map { repository, head, state in
                    .init(
                        repository: repository,
                        head: head,
                        kind: kind,
                        state: state,
                        detail: "invented \(state.description)",
                        tests: state == .green ? 1 : nil,
                        passed: state == .green ? 1 : nil,
                        run: run,
                        at: at
                    )
                },
                lint: lint.map { repository, head, tool, findings in
                    .init(repository: repository, head: head, tool: tool, findings: findings, run: run, at: at)
                }
            )
        }
    }

    extension Census.Sweep {
        public static func sited(
            at seconds: Int64,
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            found: [(rule: Swift.String, line: Cardinal)]?,
            findings: Cardinal
        ) -> Self {
            let at = Time.Instant(secondsSinceUnixEpoch: seconds)
            let run = "https://invented.example/runs/\(seconds)"
            let rules = Swift.Set((found ?? []).map(\.rule)).sorted()
            return .init(
                kind: .linux,
                run: run,
                at: at,
                results: [],
                lint: Census.Lint.Tool.allCases.map { tool in
                    .init(repository: repository, head: head, tool: tool, findings: tool == .swiftLinter ? findings : 0, run: run, at: at)
                },
                rules: (rules.isEmpty ? ["forwarder"] : rules).map { rule in
                    .init(repository: repository, head: head, tool: .swiftLinter, rule: rule, severity: .warning, findings: findings, run: run, at: at)
                },
                sites: (found ?? []).map { rule, line in
                    .init(
                        repository: repository,
                        head: head,
                        tool: .swiftLinter,
                        rule: rule,
                        severity: .warning,
                        file: "Sources/Alpha/Alpha.swift",
                        line: line,
                        column: 1,
                        message: "\(rule) at \(line)",
                        run: run,
                        at: at
                    )
                },
                sited: found == nil ? [] : [repository]
            )
        }
    }
#endif
