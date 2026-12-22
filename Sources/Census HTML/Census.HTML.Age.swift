#if HTML
    public import Census
    public import Census_Words
    public import HTML
    import Git
    import Tagged

    extension Census.HTML {
        public struct Age: Sendable {
            let lines: [Swift.String]

            public init(_ age: Census.Age, words: Census.Words = .english) {
                var lines: [Swift.String] = []
                if let run = age.run {
                    lines.append(words.asOfRun(Swift.String(run.id.underlying), Census.HTML.moment(run.at)))
                }
                for fact in age.facts {
                    let of = fact.tool?.description ?? fact.kind?.description
                    lines.append(
                        words.factAsOf(
                            [fact.source.description, of].compactMap { $0 }.joined(separator: " "),
                            Swift.String(fact.head.description.prefix(12)),
                            Census.HTML.moment(fact.at)
                        )
                    )
                }
                self.lines = lines
            }
        }
    }

    extension Census.HTML.Age: HTML.View {
        public var body: some HTML.View {
            HTML.footer {
                for line in lines {
                    HTML.p { line }
                }
            }
        }
    }
#endif
