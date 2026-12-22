#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML

    extension Census.HTML {
        public struct Repository: Sendable {
            let words: Census.Words
            let worklist: Worklist
            let checks: Checks
            let lint: Lint
            let placement: Placement?
            let comparison: Comparison?

            public init(
                _ worklist: Census.Worklist,
                checks: [Census.Check],
                lint: [Census.Lint],
                placement: Census.Placement? = nil,
                comparison: Census.Comparison? = nil,
                words: Census.Words = .english
            ) {
                self.words = words
                self.comparison = comparison.map { Comparison($0, words: words) }
                self.placement = placement.map { Placement([$0]) }
                self.worklist = Worklist(worklist)
                self.checks = Checks(checks)
                self.lint = Lint(lint)
            }
        }
    }

    extension Census.HTML.Repository: HTML.View {
        public var body: some HTML.View {
            if let placement {
                HTML.h2 { words.placement }
                placement
            }
            if let comparison {
                HTML.h2 { words.beforeAndAfterGutting }
                comparison
            }
            if placement != nil || comparison != nil {
                HTML.h2 { words.workList }
            }
            worklist
            HTML.h2 { words.checks }
            checks
            HTML.h2 { words.lint }
            lint
        }
    }
#endif
