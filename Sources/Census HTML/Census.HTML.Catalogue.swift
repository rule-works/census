#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import GitHub_API
    public import HTML
    import HTML_CSS
    import HTML_Site
    import Tagged

    extension Census.HTML {
        public struct Catalogue: Sendable {
            let words: Census.Words
            let shown: Census.Catalogue
            let whole: Census.Catalogue
            let `class`: Census.Repository.Class?
            let name: Swift.String?
            let platform: Census.Catalogue.Platform?
            let order: Census.Catalogue.Order
            let organizations: [GitHub.Owner.Login]
            let organization: GitHub.Owner.Login?
            let members: [Census.Placement]

            public init(
                _ shown: Census.Catalogue,
                of whole: Census.Catalogue,
                class: Census.Repository.Class? = nil,
                name: Swift.String? = nil,
                platform: Census.Catalogue.Platform? = nil,
                order: Census.Catalogue.Order = .name,
                organizations: [GitHub.Owner.Login] = [],
                organization: GitHub.Owner.Login? = nil,
                members: [Census.Placement] = [],
                words: Census.Words = .english
            ) {
                self.words = words
                self.shown = shown
                self.whole = whole
                self.class = `class`
                self.name = name
                self.platform = platform
                self.order = order
                self.organizations = organizations
                self.organization = organization
                self.members = members
            }
        }
    }

    extension Census.HTML.Catalogue {
        static func places(_ words: Census.Words) -> [(class: Census.Repository.Class, title: Swift.String, holds: Swift.String)] {
            [
                (.atom, words.atoms, words.atomsHold),
                (.standard, words.standards, words.standardsHold),
                (.composition, words.compositions, words.compositionsHold),
                (.extensions, words.extensions, words.extensionsHold),
                (.preInstitute, words.onTheirWay, words.onTheirWayHold),
            ]
        }

        static func title(of stated: Census.Repository.Class?, _ words: Census.Words) -> Swift.String {
            guard let stated else { return words.unclassed }
            return places(words).first { $0.class == stated }?.title ?? stated.description
        }

        static func orders(_ words: Census.Words) -> [(order: Census.Catalogue.Order, label: Swift.String)] {
            [
                (.name, words.name),
                (.used, words.mostUsed),
                (.products, words.products),
            ]
        }

        static func platforms(_ words: Census.Words) -> [(platform: Census.Catalogue.Platform, label: Swift.String)] {
            [
                (.apple, words.apple),
                (.linux, words.linux),
                (.windows, words.windows),
                (.embedded, words.embedded),
            ]
        }

        func table(of stated: Census.Repository.Class?) -> Census.HTML.Table {
            Self.table(in: self, of: stated, words)
        }

        static func table(in catalogue: Self, of stated: Census.Repository.Class?, _ words: Census.Words) -> Census.HTML.Table {
            Census.HTML.Table(
                heads: [words.package, words.whatItIs],
                rows: catalogue.shown.entries(of: stated, orderedBy: catalogue.order).map { entry in
                    Census.HTML.Row(cells: [entry.name, entry.description ?? ""], link: (0, Census.Pages.Page.entry(entry.repository).address))
                }
            )
        }

        func count(of stated: Census.Repository.Class) -> Swift.Int {
            Self.count(in: self, of: stated)
        }

        static func count(in catalogue: Self, of stated: Census.Repository.Class) -> Swift.Int {
            catalogue.whole.entries.count { $0.class == stated }
        }

        public static func organizations(of found: [Census.Placement]) -> [GitHub.Owner.Login] {
            var seen: Swift.Set<Swift.String> = []
            return found.map(\.organization)
                .filter { seen.insert($0.underlying.lowercased()).inserted }
                .sorted { $0.underlying.lowercased().utf8.lexicographicallyPrecedes($1.underlying.lowercased().utf8) }
        }

        public static func members(of found: [Census.Placement], in organization: GitHub.Owner.Login, name: Swift.String?) -> [Census.Placement] {
            let asked = name.map { $0.lowercased() }.flatMap { $0.isEmpty ? nil : $0 }
            return found.filter { placement in
                guard placement.belongs(in: organization) else { return false }
                guard let asked else { return true }
                return "\(placement.repository)".lowercased().contains(asked) || (placement.description?.lowercased().contains(asked) ?? false)
            }
            .sorted { "\($0.repository)".lowercased().utf8.lexicographicallyPrecedes("\($1.repository)".lowercased().utf8) }
        }

        static func label(of placement: Census.Placement) -> Swift.String {
            let slug = "\(placement.repository)"
            return slug.split(separator: "/").last.map(Swift.String.init) ?? slug
        }

        var membersTable: Census.HTML.Table { Self.membersTable(in: self, words) }

        static func membersTable(in catalogue: Self, _ words: Census.Words) -> Census.HTML.Table {
            let upstream = catalogue.members.contains { $0.statement.upstream != nil }
            return Census.HTML.Table(
                heads: [words.package, words.whatItIs] + (upstream ? [words.libraryAndVersion] : []),
                rows: catalogue.members.map { placement in
                    let repository = Census.Repository.ID("\(placement.repository)")
                    let held = catalogue.whole.entry(of: repository) != nil
                    var cells = [label(of: placement), placement.description ?? ""]
                    if upstream {
                        cells.append(([placement.statement.upstream] + [placement.statement.matches]).compactMap { $0 }.joined(separator: " "))
                    }
                    return Census.HTML.Row(
                        cells: cells,
                        link: (0, held ? Census.Pages.Page.entry(repository).address : "https://github.com/\(placement.repository)")
                    )
                }
            )
        }
    }

    extension Census.HTML.Catalogue: HTML.View {
        public var body: some HTML.View {
            HTML.form(action: .init(Census.Pages.address(catalogue: nil)), method: .get) {
                if let organization {
                    HTML.input.hidden(name: "organization", value: .init(organization.underlying))
                }
                if let stated = self.class {
                    HTML.input.hidden(name: "class", value: .init(stated.description))
                }
                if let platform {
                    HTML.input.hidden(name: "platform", value: .init(platform.rawValue))
                }
                if order != .name {
                    HTML.input.hidden(name: "sort", value: .init(order.rawValue))
                }
                HTML.input.search(
                    name: "name",
                    value: .init(name ?? ""),
                    placeholder: .init(words.findAPackage)
                )
                .attribute("aria-label", words.findAPackage)
                .class(HTML.Site.Class.field)
                " "
                HTML.button(type: .submit) { words.find }.class(HTML.Site.Class.action)
            }
            HTML.p {
                if self.class == nil && organization == nil {
                    HTML.strong { words.all }
                } else {
                    HTML.a(href: .init(value: Census.Pages.address(catalogue: nil, name: name, platform: platform, order: order))) { words.all }
                }
                Self.places(words).filter { count(of: $0.class) > 0 }.map { place in
                    HTML.span {
                        " · "
                        if self.class == place.class && organization == nil {
                            HTML.strong { place.title }
                        } else {
                            HTML.a(href: .init(value: Census.Pages.address(catalogue: place.class, name: name, platform: platform, order: order))) {
                                place.title
                            }
                        }
                    }
                }
                organizations.map { offered in
                    HTML.span {
                        " · "
                        if organization?.underlying.lowercased() == offered.underlying.lowercased() {
                            HTML.strong { offered.underlying }
                        } else {
                            HTML.a(href: .init(value: Census.Pages.address(catalogue: nil, name: name, organization: offered))) { offered.underlying }
                        }
                    }
                }
            }
            .class(HTML.Site.Class.soft)
            if organization == nil {
                HTML.p {
                    words.platformColon
                    if platform == nil {
                        HTML.strong { words.all }
                    } else {
                        HTML.a(href: .init(value: Census.Pages.address(catalogue: self.class, name: name, platform: nil, order: order))) { words.all }
                    }
                    Self.platforms(words).map { choice in
                        HTML.span {
                            " · "
                            if choice.platform == platform {
                                HTML.strong { choice.label }
                            } else {
                                HTML.a(
                                    href: .init(value: Census.Pages.address(catalogue: self.class, name: name, platform: choice.platform, order: order))
                                ) {
                                    choice.label
                                }
                            }
                        }
                    }
                    " · Order: "
                    Self.orders(words).enumerated().map { index, choice in
                        HTML.span {
                            if index > 0 { " · " }
                            if choice.order == order {
                                HTML.strong { choice.label }
                            } else {
                                HTML.a(
                                    href: .init(value: Census.Pages.address(catalogue: self.class, name: name, platform: platform, order: choice.order))
                                ) {
                                    choice.label
                                }
                            }
                        }
                    }
                }
                .class(HTML.Site.Class.soft)
            }
            if let organization {
                if members.isEmpty {
                    HTML.p { words.noPackageMatches }
                } else {
                    HTML.section {
                        HTML.h2 { organization.underlying }
                        membersTable
                    }
                }
            } else {
                if shown.entries.isEmpty {
                    HTML.p { words.noPackageMatches }
                }
                Self.places(words).filter { place in shown.entries.contains { $0.class == place.class } }
                    .map { place in
                        HTML.section {
                            HTML.h2 { place.title }
                            HTML.p { place.holds }.class(HTML.Site.Class.soft)
                            table(of: place.class)
                        }
                    }
                if shown.entries.contains(where: { $0.class == nil }) {
                    HTML.section {
                        HTML.h2 { words.unclassed }
                        HTML.p { words.unclassedHold }.class(HTML.Site.Class.soft)
                        table(of: nil)
                    }
                }
            }
            HTML.p {
                HTML.a(href: .init(value: Census.Pages.Page.status.address)) { words.howThePackagesStand }
                ": their number by class, their depth and their checks."
            }
            .class(HTML.Site.Class.soft)
        }
    }
#endif
