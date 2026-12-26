#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Worklist: Sendable {
            let summary: Swift.String
            let table: Table

            public init(_ worklist: Census.Worklist, words: Census.Words = .english) {
                summary =
                    Swift.String(worklist.items.count) + " items in " + Swift.String(Swift.Set(worklist.items.map(\.package)).count) + " packages."
                    + (worklist.uncomputed.map { " " + Swift.String($0.count) + " more have no action computed." } ?? "")
                    + (worklist.exceptions.map { " " + Swift.String($0.count) + " more are excepted while their issue is open." } ?? "")
                    + (worklist.sameShapes.map { " " + Swift.String($0.count) + " bodies only share a shape with another: no work." } ?? "")
                    + (worklist.apart.map { " " + Swift.String($0.count) + " copies no repair could end: no work." } ?? "")
                table = Table(
                    heads: [words.package, words.ruleOrSignal, words.action, words.detail, words.verdict],
                    rows: (worklist.items + (worklist.uncomputed ?? []) + (worklist.exceptions ?? []) + (worklist.sameShapes ?? [])
                        + (worklist.apart ?? [])).map { item in
                            Row(
                                cells: [item.package.underlying, item.source.description, item.action, item.detail, Census.HTML.Namesakes.text(of: item.verdict)],
                                link: (0, Self.address(of: item.package))
                            )
                        }
                )
            }
        }
    }

    extension Census.HTML.Worklist: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
        }
    }

    extension Census.HTML.Worklist {
        static func address(of package: Census.Package.ID) -> Swift.String {
            let components = package.underlying.split(separator: "/").prefix(2).joined(separator: "/")
            return Census.Pages.address(worklist: Census.Repository.ID(components))
        }
    }
#endif
