#if HTML
    public import Census
    public import Census_Words
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Traits: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let table: Table

            public init(_ traits: [Census.Traits.Derived], words: Census.Words = .english) {
                self.words = words
                let missing = traits.reduce(0) { $0 + $1.required.count { !$0.isNamed } }
                let unneeded = traits.reduce(0) { $0 + $1.unneeded.count }
                summary =
                    Swift.String(traits.count) + " dependencies: " + Swift.String(missing) + " traits to name, "
                    + Swift.String(unneeded) + " named without need."
                table = Table(
                    heads: [words.package, words.dependency, words.named, words.toName, words.withoutNeed],
                    rows: traits.map { derived in
                        Row(
                            cells: [
                                derived.package.underlying, derived.dependency.identity.underlying,
                                derived.named.joined(separator: ", "),
                                derived.required.filter { !$0.isNamed }
                                    .map { "\($0.traits.joined(separator: " or ")) for \($0.product.underlying)" }
                                    .joined(separator: "; "),
                                derived.unneeded.joined(separator: ", "),
                            ],
                            link: nil
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Traits: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }
#endif
