#if HTML
    public import Census
    public import Census_Words
    import Git
    public import HTML
    import HTML_CSS
    import Tagged

    extension Census.HTML {
        // UNFROZEN: A page's parts; they change with the page.
        public struct Unused: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ unused: Census.Unused, words: Census.Words = .english) {
                self.words = words
                summary =
                    Swift.String(unused.names.unused.count) + " of " + Swift.String(unused.names.all.count) + " public names ("
                    + Swift.String(unused.unused.count) + " of " + Swift.String(unused.symbols.count)
                    + " symbols) are used by no other repository of the fleet; " + Swift.String(unused.dependents.count)
                    + (unused.dependents.count == 1 ? " dependent" : " dependents")
                    + ". A report: it gates nothing. Read by rule codes unused from " + unused.repository.underlying + " at "
                    + unused.head.description + (unused.platform.isEmpty ? "" : " on " + unused.platform) + "."
                let ordered = unused.unused + unused.symbols.filter { !$0.dependents.isEmpty }
                table = Table(
                    heads: [words.module, words.symbol, words.kindLabel, words.word, words.state, words.dependents],
                    rows: ordered.map { symbol in
                        Row(
                            cells: [
                                symbol.module, symbol.name, symbol.kind, symbol.word, symbol.dependents.isEmpty ? "unused" : "used",
                                symbol.dependents.joined(separator: ", "),
                            ],
                            link: nil
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Unused: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }.class(HTML.Site.Class.lead)
            table
        }
    }
#endif
