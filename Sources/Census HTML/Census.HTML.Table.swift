#if HTML
    public import Census
    public import HTML
    import HTML_CSS
    import HTML_Site
    import Product_Macro

    extension Census.HTML {
        @Memberwise
        public struct Table: Swift.Sendable {
            let heads: [Swift.String]
            let rows: [Row]
            @Default([]) let numbers: Swift.Set<Swift.Int>
        }
    }

    extension Census.HTML.Table: HTML.View {
        public var body: some HTML.View {
            HTML.Site.Table(heads, numbers: numbers) {
                rows.map { row in
                    HTML.tr {
                        row.cells.indices.map { index in
                            HTML.Site.Cell(index < heads.count ? heads[index] : "") {
                                if let link = row.link, link.cell == index {
                                    HTML.a(href: .init(value: link.address)) { row.cells[index] }
                                } else {
                                    row.cells[index]
                                }
                            }
                            .attribute("class", numbers.contains(index) ? HTML.Site.Class.number.rawValue : nil)
                        }
                    }
                }
            }
        }
    }
#endif
