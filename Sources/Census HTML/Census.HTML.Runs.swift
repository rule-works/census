#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged
    import Time

    extension Census.HTML {
        public struct Runs: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ runs: [Census.Run], words: Census.Words = .english) {
                self.words = words
                summary = Swift.String(runs.count) + " runs, the newest first."
                table = Table(
                    heads: [words.run, words.name, words.readAt],
                    rows: runs.reversed().map { run in
                        Row(
                            cells: [Swift.String(run.id.underlying), run.name, Census.HTML.moment(run.at)],
                            link: (0, Census.Pages.address(worklist: nil, run: run.id))
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Runs: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
