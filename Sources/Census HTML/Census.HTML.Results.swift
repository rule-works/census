#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    import Git
    public import HTML
    import Tagged
    import Time

    extension Census.HTML {
        public struct Results: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ results: [Census.Result], words: Census.Words = .english) {
                self.words = words
                summary =
                    Census.Check.State.allCases.map { state in Swift.String(results.count { $0.state == state }) + " " + state.description }
                    .joined(separator: ", ") + ", in the results kept."
                func number(_ value: Cardinal?) -> Swift.String { value.map { Swift.String(Swift.Int(clamping: $0)) } ?? "" }
                table = Table(
                    heads: [words.repositoryLabel, words.kindLabel, words.state, words.reason, words.finished, words.tests, words.testSeconds, words.seconds, words.head, words.detail],
                    rows: results.map { result in
                        Row(
                            cells: [
                                result.repository.underlying, result.kind.description, result.state.description,
                                result.reason?.description ?? "", Census.HTML.moment(result.at), number(result.tests),
                                number(result.testSeconds), number(result.seconds), result.head.description, result.detail,
                            ],
                            link: (0, Census.Pages.address(worklist: result.repository))
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Results: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
