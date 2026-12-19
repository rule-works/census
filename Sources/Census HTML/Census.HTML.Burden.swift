#if HTML
    public import Census
    public import Census_Words
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Burden: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ burdens: [Census.Burden], words: Census.Words = .english) {
                self.words = words
                let resolved = burdens.reduce(0) { $0 + $1.resolved }
                summary =
                    Swift.String(burdens.count) + " libraries: their users resolve " + Swift.String(resolved)
                    + " packages they do not build."
                table = Table(
                    heads: [words.library, words.user, words.takes, words.resolvedNotBuilt, words.keptByATrait],
                    rows: burdens.flatMap { burden in
                        burden.users.map { user in
                            Row(
                                cells: [
                                    burden.package.underlying, user.package.underlying,
                                    user.products.joined(separator: ", "),
                                    user.resolved.joined(separator: ", "),
                                    user.kept.joined(separator: ", "),
                                ],
                                link: nil
                            )
                        }
                    }
                )
            }
        }
    }

    extension Census.HTML.Burden: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
