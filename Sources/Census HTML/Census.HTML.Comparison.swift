#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    import Git
    public import HTML
    import HTML_CSS
    import Sweep
    import Tagged

    extension Census.HTML {
        // UNFROZEN: A page's parts; they change with the page.
        public struct Comparison: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let builds: Table
            let tests: Table
            let measures: Table

            public init(_ comparison: Census.Comparison, words: Census.Words = .english) {
                self.words = words
                summary =
                    "Before gutting, at " + (comparison.version.map { "version " + $0 + ", " } ?? "") + comparison.baseline.description + ", beside "
                    + (comparison.head.map { "the current head, " + $0.description } ?? "the current head, which no run has read") + "."
                builds = Table(
                    heads: [words.platform, words.before, words.testsBefore, words.after, words.testsAfter],
                    rows: comparison.builds.map { build in
                        Row(
                            cells: [
                                build.platform.description, build.before?.state.description ?? "", Self.number(build.before?.tests),
                                build.after?.state.description ?? "", Self.number(build.after?.tests),
                            ],
                            link: nil
                        )
                    },
                    numbers: [2, 4]
                )
                tests = Table(
                    heads: [words.platform, words.test, words.before, words.reason],
                    rows: comparison.builds.flatMap { build in
                        (build.before?.unpassed ?? []).map { unpassed in
                            Row(cells: [build.platform.description, unpassed.test, unpassed.outcome.description, unpassed.reason ?? ""], link: nil)
                        }
                    }
                )
                measures = Table(
                    heads: [words.measure, words.of, words.platform, words.before, words.after, words.change, words.factor, words.load],
                    rows: comparison.measures.map { row in
                        Row(
                            cells: [
                                row.metric.unit, row.suite, row.platform?.description ?? "", Self.number(row.before), Self.number(row.after),
                                Self.change(row), row.factor.map { "\($0)" } ?? "",
                                row.load.map { $0.isWeak ? "\($0) (weak)" : "\($0)" } ?? "",
                            ],
                            link: nil
                        )
                    },
                    numbers: [3, 4, 5, 6]
                )
            }
        }
    }

    extension Census.HTML.Comparison {
        static func number(_ value: Cardinal?) -> Swift.String {
            value.map { Swift.String(Swift.Int(clamping: $0)) } ?? ""
        }

        static func change(_ row: Census.Comparison.Row) -> Swift.String {
            guard let before = row.before, let after = row.after else { return "" }
            let change = Swift.Int(clamping: after) - Swift.Int(clamping: before)
            return change > 0 ? "+\(change)" : "\(change)"
        }
    }

    extension Census.HTML.Comparison: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            if !builds.rows.isEmpty { builds }
            if !tests.rows.isEmpty { tests }
            if !measures.rows.isEmpty { measures }
            if builds.rows.isEmpty, measures.rows.isEmpty { HTML.p { words.nothingMeasuredYet } }
        }
    }
#endif
