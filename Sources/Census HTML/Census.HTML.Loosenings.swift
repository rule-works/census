#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    import Git
    public import HTML
    import Path
    import Tagged

    extension Census.HTML {
        public struct Loosenings: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ loosenings: [Census.Loosening], words: Census.Words = .english) {
                self.words = words
                summary =
                    Swift.String(loosenings.count) + " test expectations removed or loosened, newest first, of which "
                    + Swift.String(loosenings.count { !$0.named }) + " in a commit whose message does not name the test or its file. "
                    + "At most " + Swift.String(Swift.Int(clamping: Census.Loosening.listed)) + " are shown."
                table = Table(
                    heads: [words.repositoryLabel, words.commit, words.file, words.line, words.kindLabel, words.test, words.named],
                    rows: loosenings.map { loosening in
                        Row(
                            cells: [
                                loosening.repository.underlying, loosening.commit.description, loosening.file.description,
                                Swift.String(Swift.Int(clamping: loosening.line)), loosening.kind, loosening.test,
                                loosening.named ? "yes" : "no",
                            ],
                            link: (0, Census.Pages.Page.loosenings(loosening.repository).address)
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Loosenings: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
