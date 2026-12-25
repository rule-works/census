#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Gaps: Sendable {
            let summary: Swift.String
            let table: Table

            public init(_ held: Census.Gaps, words: Census.Words = .english) {
                let left = Swift.Int(clamping: held.left)
                summary =
                    Swift.String(held.gaps.count) + " counts in which a fork does more work than its original on the same load, ranked by factor times "
                    + "the users of the most used rule.codes package it takes." + (left == 0 ? "" : " " + Swift.String(left) + " more are not shown.")
                    + " Counts of allocations and of instructions are judged; time is not. The original's tests are a weak load."
                table = Table(
                    heads: [words.repositoryLabel, words.factor, words.measure, words.of, words.platform, words.load, words.before, words.after, words.users],
                    rows: held.gaps.map { gap in
                        Row(
                            cells: [
                                gap.repository.underlying, "\(gap.factor)", gap.metric.unit, gap.suite, gap.platform.description,
                                gap.load.isWeak ? "\(gap.load) (weak)" : "\(gap.load)", Swift.String(Swift.Int(clamping: gap.before)),
                                Swift.String(Swift.Int(clamping: gap.after)), Swift.String(Swift.Int(clamping: gap.users)),
                            ],
                            link: (0, Census.Pages.Page.comparison(gap.repository, nil).address)
                        )
                    },
                    numbers: [1, 6, 7, 8]
                )
            }
        }
    }

    extension Census.HTML.Gaps: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            if !table.rows.isEmpty { table }
        }
    }
#endif
