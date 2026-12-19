#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Findings: Sendable {
            let words: Census.Words
            let rules: [Link]
            let table: Table

            public init(_ findings: [Census.Finding], words: Census.Words = .english) {
                self.words = words
                rules = Census.Rule.allCases.map { rule in
                    Link(address: Census.Pages.address(findings: rule), label: rule.rawValue + " (" + Swift.String(findings.count { $0.rule == rule }) + ")")
                }
                table = Table(
                    heads: [words.rule, words.package, words.detail],
                    rows: findings.map { finding in
                        Row(cells: [finding.rule.rawValue, finding.package.underlying, finding.detail], link: (1, Census.HTML.Worklist.address(of: finding.package)))
                    }
                )
            }
        }
    }

    extension Census.HTML.Findings: HTML.View {
        public var body: some HTML.View {
            HTML.ul {
                rules.map { rule in HTML.li { HTML.a(href: .init(value: rule.address)) { rule.label } } }
            }
            table
        }
    }
#endif
