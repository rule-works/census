#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import GitHub_API
    public import HTML
    import HTML_CSS
    public import HTML_Site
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
            let organizations: [GitHub.API.Owner.Login]
            let organization: GitHub.API.Owner.Login?
            let members: [Census.Placement]
            let examples: [Census.Repository.ID: HTML::HTML.Site.Code]

            public init(
                _ shown: Census.Catalogue,
                of whole: Census.Catalogue,
                class: Census.Repository.Class? = nil,
                name: Swift.String? = nil,
                platform: Census.Catalogue.Platform? = nil,
                order: Census.Catalogue.Order = .name,
                organizations: [GitHub.API.Owner.Login] = [],
                organization: GitHub.API.Owner.Login? = nil,
                members: [Census.Placement] = [],
                examples: [Census.Repository.ID: HTML::HTML.Site.Code] = [:],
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
                self.examples = examples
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

        /// How many cards of a class the whole catalogue shows; its own page shows them all.
        static let shelf = 8

        /// Whether a visitor chose nothing, so that each class shows only its most used packages.
        var open: Swift.Bool { self.class == nil && name == nil && platform == nil && order == .name }

        func cards(of stated: Census.Repository.Class?) -> [HTML::HTML.Site.Gallery.Card] {
            let entries = shown.entries(of: stated, orderedBy: open ? .used : order)
            return (open ? Swift.Array(entries.prefix(Self.shelf)) : Swift.Array(entries)).map(card)
        }

        func card(_ entry: Census.Catalogue.Entry) -> HTML::HTML.Site.Gallery.Card {
            let owner = entry.repository.underlying.split(separator: "/").first.map(Swift.String.init) ?? ""
            return .init(
                entry.name,
                to: Census.Pages.Page.entry(entry.repository).address,
                facts: [owner] + (entry.taken.isEmpty ? [] : [words.usedByCount(entry.taken.count)]),
                text: entry.description,
                code: code(of: entry.repository)
            )
        }

        /// The package's own example, or the line that adds it.
        func code(of repository: Census.Repository.ID) -> HTML::HTML.Site.Code {
            examples[repository] ?? .init(".package(\n  url: \"https://github.com/\(repository.underlying)\",\n  branch: \"main\"\n)")
        }

        var memberCards: [HTML::HTML.Site.Gallery.Card] {
            members.map { placement in
                let repository = Census.Repository.ID("\(placement.repository)")
                let held = placement.class == .fork || whole.entry(of: repository) != nil
                var facts: [Swift.String] = []
                if let upstream = placement.statement.upstream {
                    facts.append(words.replaces(Census.HTML.Entry.source(of: upstream)))
                }
                if let matches = placement.statement.matches { facts.append(matches) }
                return .init(
                    Self.label(of: placement),
                    to: held ? Census.Pages.Page.entry(repository).address : "https://github.com/\(placement.repository)",
                    facts: facts.isEmpty ? [placement.organization.underlying] : facts,
                    text: placement.description,
                    code: code(of: repository)
                )
            }
        }

        func count(of stated: Census.Repository.Class) -> Swift.Int {
            Self.count(in: self, of: stated)
        }

        static func count(in catalogue: Self, of stated: Census.Repository.Class) -> Swift.Int {
            catalogue.whole.entries.count { $0.class == stated }
        }

        public static func organizations(of found: [Census.Placement]) -> [GitHub.API.Owner.Login] {
            var seen: Swift.Set<Swift.String> = []
            return found.map(\.organization)
                .filter { seen.insert($0.underlying.lowercased()).inserted }
                .sorted { $0.underlying.lowercased().utf8.lexicographicallyPrecedes($1.underlying.lowercased().utf8) }
        }

        public static func members(of found: [Census.Placement], in organization: GitHub.API.Owner.Login, name: Swift.String?) -> [Census.Placement] {
            let asked = name.map { $0.lowercased() }.flatMap { $0.isEmpty ? nil : $0 }
            return found.filter { placement in
                guard placement.belongs(in: organization) else { return false }
                guard let asked else { return true }
                return "\(placement.repository)".lowercased().contains(asked) || (placement.description?.lowercased().contains(asked) ?? false)
            }
            .sorted { "\($0.repository)".lowercased().utf8.lexicographicallyPrecedes("\($1.repository)".lowercased().utf8) }
        }

        func address(class stated: Census.Repository.Class?) -> Swift.String {
            Census.Pages.address(catalogue: stated, name: name, platform: platform, order: order)
        }

        func address(platform: Census.Catalogue.Platform?) -> Swift.String {
            Census.Pages.address(catalogue: self.class, name: name, platform: platform, order: order)
        }

        func address(order: Census.Catalogue.Order) -> Swift.String {
            Census.Pages.address(catalogue: self.class, name: name, platform: platform, order: order)
        }

        static func label(of placement: Census.Placement) -> Swift.String {
            let slug = "\(placement.repository)"
            return slug.split(separator: "/").last.map(Swift.String.init) ?? slug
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
            HTML.Site.Chips(
                [.init(words.all, to: address(class: nil))]
                    + Self.places(words).filter { count(of: $0.class) > 0 }.map { .init($0.title, to: address(class: $0.class)) }
                    + organizations.map { .init($0.underlying, to: Census.Pages.address(catalogue: nil, name: name, organization: $0)) },
                current: organization.map { chosen in
                    Census.Pages.address(catalogue: nil, name: name, organization: organizations.first { $0.underlying.lowercased() == chosen.underlying.lowercased() } ?? chosen)
                } ?? address(class: self.class),
                label: words.packages
            )
            if organization == nil {
                HTML.Site.Chips(
                    [.init(words.all, to: address(platform: nil))] + Self.platforms(words).map { .init($0.label, to: address(platform: $0.platform)) },
                    current: address(platform: platform),
                    label: words.platformColon
                )
            }
            if organization == nil, !open {
                HTML.Site.Chips(Self.orders(words).map { .init($0.label, to: address(order: $0.order)) }, current: address(order: order), label: words.sort)
            }
            if let organization {
                if members.isEmpty {
                    HTML.p { words.noPackageMatches }
                } else {
                    HTML.section {
                        HTML.h2 { organization.underlying }
                        HTML.Site.Gallery(memberCards)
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
                            HTML.p {
                                place.holds
                                if open, count(of: place.class) > Self.shelf {
                                    " "
                                    HTML.a(href: .init(value: address(class: place.class))) { words.seeAll(count(of: place.class)) }
                                }
                            }
                            .class(HTML.Site.Class.soft)
                            HTML.Site.Gallery(cards(of: place.class))
                        }
                    }
                if shown.entries.contains(where: { $0.class == nil }) {
                    HTML.section {
                        HTML.h2 { words.unclassed }
                        HTML.p { words.unclassedHold }.class(HTML.Site.Class.soft)
                        HTML.Site.Gallery(cards(of: nil))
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
