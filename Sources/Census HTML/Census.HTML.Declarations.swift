#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    import Cardinal
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Declarations: Sendable {
            let summary: Swift.String
            let table: Table

            public init(_ matches: Census.Interface.Matches, words: Census.Words = .english) {
                let shown = matches.matches.count
                summary =
                    Swift.String(shown) + (shown == 1 ? " public declaration holds " : " public declarations hold ")
                    + matches.words.joined(separator: ", ") + " in its name or signature, the lowest package first"
                    + (matches.left == 0 ? "." : "; " + Swift.String(Swift.Int(clamping: matches.left)) + " more are left.")
                table = Table(
                    heads: [words.repositoryLabel, words.depth, words.module, words.kindLabel, words.name, words.declarations],
                    rows: matches.matches.map { match in
                        Row(
                            cells: [
                                match.repository.underlying,
                                match.depth.map { Swift.String(Swift.Int(clamping: $0)) } ?? "",
                                match.module,
                                match.kind,
                                match.name,
                                match.declaration,
                            ],
                            link: (0, Census.Pages.Page.interface(match.repository).address)
                        )
                    },
                    numbers: [1]
                )
            }
        }
    }

    extension Census.HTML.Declarations: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
