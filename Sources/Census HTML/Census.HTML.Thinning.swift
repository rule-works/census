#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Thinning: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let repositories: Table
            let imports: Table

            public init(_ thinning: Census.Thinning, words: Census.Words = .english) {
                self.words = words
                summary =
                    Swift.String(thinning.repositories.count) + " top-heavy repositories, "
                    + Swift.String(thinning.imports.count) + " repeated low-level imports."
                repositories = Table(
                    heads: [words.repositoryLabel, words.classLabel, words.rootLines, words.leafLines, words.rootTargets, words.leafTargets, words.signal],
                    rows: thinning.repositories.map { entry in
                        Row(
                            cells: [
                                entry.repository.underlying,
                                entry.class.rawValue,
                                Swift.String(Swift.Int(clamping: entry.root.lines)),
                                Swift.String(Swift.Int(clamping: entry.leaf.lines)),
                                Swift.String(Swift.Int(clamping: entry.root.targets)),
                                Swift.String(Swift.Int(clamping: entry.leaf.targets)),
                                entry.signal,
                            ],
                            link: (0, Census.Pages.address(worklist: entry.repository))
                        )
                    }
                )
                imports = Table(
                    heads: [words.module, words.kindLabel, words.depth, words.repositories, words.targets, words.files],
                    rows: thinning.imports.map { entry in
                        Row(
                            cells: [
                                entry.module,
                                entry.kind.rawValue,
                                entry.depth.map { Swift.String(Swift.Int(clamping: $0)) } ?? "",
                                entry.repositories.map(\.underlying).joined(separator: ", "),
                                Swift.String(Swift.Int(clamping: entry.targets)),
                                Swift.String(Swift.Int(clamping: entry.files)),
                            ],
                            link: nil
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Thinning: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            HTML.h2 { words.topHeavyRepositories }
            repositories
            HTML.h2 { words.repeatedLowLevelImports }
            imports
        }
    }
#endif
