#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    import Git
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Harness: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ harness: [Census.Harness.Result], words: Census.Words = .english) {
                self.words = words
                let kept = harness.filter { $0.verdict == "kept" }
                summary =
                    Swift.String(harness.count) + " results: " + Swift.String(kept.count) + " kept, "
                    + Swift.String(harness.count { $0.verdict == "discarded" }) + " discarded, "
                    + Swift.String(harness.count { $0.verdict == "unchanged" }) + " unchanged. The kept changes take "
                    + Swift.String(kept.reduce(0) { $0 + Swift.Int(clamping: $1.before) }) + " findings to "
                    + Swift.String(kept.reduce(0) { $0 + Swift.Int(clamping: $1.after) })
                    + "; a kept change is in its repository once it was applied there."
                table = Table(
                    heads: [words.repositoryLabel, words.tool, words.verdict, words.before, words.after, words.reason, words.head],
                    rows: harness.map { result in
                        Row(
                            cells: [
                                result.repository.underlying, result.tool, result.verdict,
                                Swift.String(Swift.Int(clamping: result.before)), Swift.String(Swift.Int(clamping: result.after)),
                                result.reason, result.head.description,
                            ],
                            link: (0, Census.Pages.address(worklist: result.repository))
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Harness: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
