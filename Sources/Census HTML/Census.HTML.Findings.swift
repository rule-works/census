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

            public init(_ answer: Census.Findings, words: Census.Words = .english) {
                self.words = words
                let findings = answer.findings
                rules = Census.Rule.allCases.map { rule in
                    let count = Swift.String(findings.count { $0.rule == rule })
                    let label = Self.label(of: rule, count: count, reading: answer.rules.first { $0.rule == rule }, words: words)
                    return Link(address: Census.Pages.Page.findings(nil, rule).address, label: label)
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

    extension Census.HTML.Findings {
        static func label(of rule: Census.Rule, count: Swift.String, reading: Census.Rule.Reading?, words: Census.Words) -> Swift.String {
            let counted = rule.rawValue + " (" + count + ")"
            guard let reading else { return counted }
            guard reading.isRead else { return words.ruleNotRead(rule.rawValue) }
            let unread = reading.unread.reduce(0) { $0 + Swift.Int(clamping: $1.packages) }
            return unread == 0 ? counted : words.rulePartlyRead(rule.rawValue, count, Swift.String(unread))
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
