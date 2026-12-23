#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import HTML_CSS
    import HTML_Site

    extension Census.HTML {
        public struct Status: Sendable {
            let words: Census.Words
            let status: Census.Status
            let table: Table
            let classes: Table
            let depths: Table
            let exceptions: Table

            static func unclassed(of catalogue: Census.Catalogue, _ words: Census.Words) -> [Row] {
                let count = catalogue.entries.count { $0.class == nil }
                guard count > 0 else { return [] }
                return [Row(cells: [words.unclassed, Swift.String(count)], link: (0, Census.Pages.address(catalogue: nil)))]
            }

            public init(_ status: Census.Status, catalogue: Census.Catalogue = .init([]), words: Census.Words = .english) {
                self.words = words
                self.status = status
                classes = Table(
                    heads: [words.classLabel, words.packages],
                    rows: Census.HTML.Catalogue.places(words).compactMap { place in
                        let count = catalogue.entries.count { $0.class == place.class }
                        guard count > 0 else { return nil }
                        return Row(cells: [place.title, Swift.String(count)], link: (0, Census.Pages.address(catalogue: place.class)))
                    } + Self.unclassed(of: catalogue, words),
                    numbers: [1]
                )
                depths = Table(
                    heads: [words.package, words.classLabel, words.depth, words.products, words.dependsOn, words.usedBy],
                    rows: catalogue.entries.map { entry in
                        Row(
                            cells: [
                                entry.name, Census.HTML.Catalogue.title(of: entry.class, words), Swift.String(Swift.Int(clamping: entry.depth)),
                                Swift.String(entry.products.count), Swift.String(entry.takes.count), Swift.String(entry.taken.count),
                            ],
                            link: (0, Census.Pages.Page.entry(entry.repository).address)
                        )
                    },
                    numbers: [2, 3, 4, 5]
                )
                table = Table(
                    heads: [words.check, words.green, words.red, words.excepted, words.exceptedWithoutAnOpenIssue, words.empty, words.offPlatform, words.notChecked],
                    rows: status.platforms.map { platform in
                        Row(
                            cells: [
                                platform.kind.description, Self.number(platform.green), Self.number(platform.red),
                                Self.number(platform.excepted), Self.number(platform.unexcepted),
                                Self.number(platform.empty), Self.number(platform.offplatform),
                                Self.number(platform.unchecked),
                            ],
                            link: (0, Census.Pages.Page.checks(nil, platform.kind, nil).address)
                        )
                    },
                    numbers: [1, 2, 3, 4, 5, 6, 7]
                )
                exceptions = Table(
                    heads: [words.repositoryLabel, words.check, words.issue, words.issueState, words.who],
                    rows: status.exceptions.map { held in
                        Row(
                            cells: [
                                held.repository.underlying, held.exception.kind.description, held.exception.issue.description,
                                held.state.map { "\($0)" } ?? "not read", held.exception.who,
                            ],
                            link: (0, Census.Pages.Page.entry(held.repository).address)
                        )
                    },
                    numbers: []
                )
            }
        }
    }

    extension Census.HTML.Status {
        static func number(_ count: Cardinal) -> Swift.String {
            Swift.String(Swift.Int(clamping: count))
        }
    }

    extension Census.HTML.Status: HTML.View {
        public var body: some HTML.View {
            HTML.p { "\(Self.number(status.packages)) packages: how many of each class, how deep each sits, and what the latest check of each found." }
                .class(HTML.Site.Class.lead)
            HTML.h2 { words.checks }
            if status.platforms.isEmpty {
                HTML.p { words.noCheckIsRecordedYet }
            } else {
                table
            }
            HTML.p {
                words.statusNote
                HTML.a(href: .init(value: Census.Pages.address(worklist: nil))) { words.workListLower }
                words.statusItems(Self.number(status.work))
            }
            HTML.h2 { words.exceptions }
            if status.exceptions.isEmpty {
                HTML.p { words.noExceptionIsHeld }
            } else {
                exceptions
            }
            HTML.h2 { words.classes }
            classes
            HTML.h2 { words.depth }
            HTML.p { words.depthNote }
                .class(HTML.Site.Class.soft)
            depths
        }
    }
#endif
