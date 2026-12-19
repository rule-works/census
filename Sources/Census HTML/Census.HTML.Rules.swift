#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    import Git
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Rules: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let totals: Table
            let counts: Table

            public init(_ rules: Census.Lint.Rules, words: Census.Words = .english) {
                self.words = words
                summary =
                    Swift.String(rules.totals.reduce(0) { $0 + Swift.Int(clamping: $1.findings) }) + " findings of "
                    + Swift.String(rules.totals.count) + " rules."
                totals = Table(
                    heads: [words.rule, words.tool, words.severity, words.findings, words.repositories],
                    rows: rules.totals.map { total in
                        Row(
                            cells: [
                                total.rule, total.tool.description, total.severity.description,
                                Swift.String(Swift.Int(clamping: total.findings)), Swift.String(Swift.Int(clamping: total.repositories)),
                            ],
                            link: (0, Census.Pages.address(rules: nil, tool: total.tool, rule: total.rule))
                        )
                    }
                )
                counts = Table(
                    heads: [words.repositoryLabel, words.tool, words.rule, words.severity, words.findings, words.head],
                    rows: rules.counts.map { count in
                        Row(
                            cells: [
                                count.repository.underlying, count.tool.description, count.rule, count.severity.description,
                                Swift.String(Swift.Int(clamping: count.findings)), count.head.description,
                            ],
                            link: (0, Census.Pages.address(worklist: count.repository))
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Rules: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            totals
            HTML.h2 { words.byRepository }
            counts
        }
    }
#endif
