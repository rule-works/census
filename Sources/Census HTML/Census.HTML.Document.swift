#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import HTML_CSS
    public import HTML_Site
    import IETF_RFC_5646
    import ISO_639

    extension Census.HTML {
        public struct Document<Content: HTML.View & Sendable>: Sendable {
            let title: Swift.String
            let copy: Swift.String
            let setting: HTML.Site.Setting
            let words: Census.Words
            let current: Swift.String
            let tabs: Swift.Bool
            let content: Content
            let age: Census.Age?

            public init(
                title: Swift.String,
                copy: Swift.String,
                setting: HTML.Site.Setting? = nil,
                words: Census.Words = .english,
                current: Swift.String? = nil,
                tabs: Swift.Bool = true,
                age: Census.Age? = nil,
                content: Content
            ) {
                self.title = title
                self.copy = copy
                self.words = words
                self.setting = setting ?? Census.HTML.setting(words)
                self.current = current ?? Census.Pages.address(catalogue: nil)
                self.tabs = tabs
                self.content = content
                self.age = age
            }
        }
    }

    extension Census.HTML {
        public static let setting = Census.HTML.setting(.english)

        public static func setting(_ words: Census.Words) -> HTML.Site.Setting {
            HTML.Site.Setting(
                mark: .init(words.census, to: Census.Pages.address(catalogue: nil)),
                labels: .init(name: words.menu, toggle: words.toggleSidebar, close: words.closeMenu, account: words.yourMenu, guest: words.guest, absent: words.notSignedIn)
            )
        }

        static func sections(_ words: Census.Words) -> [HTML.Site.Link] {
            [
                .init(words.packages, to: Census.Pages.address(catalogue: nil)),
                .init(words.status, to: Census.Pages.Page.status.address),
                .init(words.workListLower, to: Census.Pages.address(worklist: nil)),
                .init(words.findings, to: Census.Pages.Page.findings(nil, nil).address),
                .init(words.thinning, to: Census.Pages.Page.thinning(nil, nil).address),
                .init(words.roles, to: Census.Pages.Page.roles(nil, nil).address),
                .init(words.namesakes, to: Census.Pages.Page.namesakes(nil, nil).address),
                .init(words.shapes, to: Census.Pages.Page.shapes(nil, nil).address),
                .init(words.locks, to: Census.Pages.Page.locks(nil, nil).address),
                .init(words.loosenedTests, to: Census.Pages.Page.loosenings(nil).address),
                .init(words.gaps, to: Census.Pages.Page.gaps(nil, nil).address),
                .init(words.runs, to: Census.Pages.Page.runs.address),
                .init(words.checks, to: Census.Pages.Page.checks(nil, nil, nil).address),
                .init(words.lint, to: Census.Pages.Page.lint(nil, nil).address),
            ]
        }
    }

    extension Census.HTML.Document: HTML.View {
        public var body: some HTML.View {
            HTML.Site.Document(
                setting.site,
                title: "\(title) · \(setting.frame.sidebar.mark.label)",
                language: IETF.RFC.`5646`.Tag(language: .en)
            ) {
                HTML.Site.Frame.View(setting.frame, width: .wide, current: current) {
                    if tabs {
                        HTML.Site.Chips(Census.HTML.sections(words) + [.init(words.json, to: copy)], current: current)
                    }
                    HTML.h1 { title }
                    content
                    if let age {
                        Census.HTML.Age(age, words: words)
                    }
                }
            }
        }
    }
#endif
