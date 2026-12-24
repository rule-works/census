#if HTML
    import Cardinal
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import HTML_CSS
    public import HTML_Site
    import Tagged

    extension Census.HTML {
        // UNFROZEN: A page's parts; they change with the page.
        public struct Entry: Sendable {
            let words: Census.Words
            let entry: Census.Catalogue.Entry
            let licence: Census.Catalogue.Licence?
            let placement: Census.Placement?
            let example: HTML::HTML.Site.Code?
            let rawChecks: [Census.Check]
            let checks: Table
            let lint: Lint

            public init(
                _ entry: Census.Catalogue.Entry,
                licence: Census.Catalogue.Licence? = nil,
                checks: [Census.Check],
                lint: [Census.Lint],
                placement: Census.Placement? = nil,
                example: HTML::HTML.Site.Code? = nil,
                words: Census.Words = .english
            ) {
                self.words = words
                self.entry = entry
                self.licence = licence
                self.placement = placement
                self.example = example
                self.rawChecks = checks
                self.checks = Table(
                    heads: [words.check, words.state, words.since, words.detail],
                    rows: checks.map { check in
                        Row(cells: [check.kind.description, check.state.description, Census.HTML.moment(check.since), check.detail], link: nil)
                    }
                )
                self.lint = Lint(lint)
            }
        }
    }

    extension Census.HTML.Entry {
        var summary: Swift.String { .init(summary: self) }

        var facts: [Swift.String] { .init(facts: self) }

        var source: Swift.String { .init(source: self) }

        /// A repository's address as its owner and name.
        static func source(of address: Swift.String) -> Swift.String {
            let start = "https://github.com/"
            let name = address.hasPrefix(start) ? address.dropFirst(start.count) : address[...]
            return Swift.String(name.hasSuffix(".git") ? name.dropLast(4) : name)
        }

        /// The line of a manifest to take out and the one to put in its place, when the package is a fork.
        var swap: Swift.String? {
            guard let statement = placement?.statement, let upstream = statement.upstream else { return nil }
            let version = statement.matches.map { #"from: "\#($0)""# } ?? "…"
            return """
                - .package(url: "https://github.com/\(Self.source(of: upstream))", \(version))
                + .package(url: "\(source)", branch: "main")
                """
        }

        var dependency: Swift.String { .init(dependency: self) }

        static func links(_ repositories: [Census.Repository.ID]) -> [Census.HTML.Link] {
            repositories.map { repository in
                Census.HTML.Link(
                    address: Census.Pages.Page.entry(repository).address,
                    label: repository.underlying.split(separator: "/").last.map(Swift.String.init)
                        ?? repository.underlying
                )
            }
        }
    }

    extension Swift.String {
        init(summary page: Census.HTML.Entry) {
            if page.entry.class == .fork {
                let upstream = page.placement?.statement.upstream.map { " of " + Census.HTML.Entry.source(of: $0) } ?? ""
                self = "A fork\(upstream)\(page.placement?.statement.matches.map { ", which matches its version " + $0 } ?? "")."
                return
            }
            let computed =
                page.entry.computed.flatMap { $0 == page.entry.class ? nil : " (computed from what it takes: \($0))" } ?? ""
            let stated = page.entry.class.map { "class \($0)" } ?? "no stated class"
            self = "A Swift package of \(stated)\(computed), at depth \(Swift.Int(clamping: page.entry.depth))."
        }

        init(source page: Census.HTML.Entry) {
            self = "https://github.com/" + page.entry.repository.underlying
        }

        init(dependency page: Census.HTML.Entry) {
            let identity = page.entry.name
            self =
                ([#".package(url: "\#(page.source)", branch: "main")"#]
                + page.entry.products.map { #".product(name: "\#($0)", package: "\#(identity)")"# })
                .joined(separator: "\n")
        }
    }

    extension [Swift.String] {
        init(facts page: Census.HTML.Entry) {
            var parts: [Swift.String] = []
            if !page.rawChecks.isEmpty {
                let green = page.rawChecks.count { $0.isProvenGreen }
                let unmeasured = page.rawChecks.count { $0.isUnproven }
                let red = page.rawChecks.count { $0.state == .red }
                var states: [Swift.String] = []
                if green > 0 { states.append("\(green) green") }
                if unmeasured > 0 { states.append("\(unmeasured) not measured") }
                if red > 0 { states.append("\(red) red") }
                for state in [Census.Check.State.excepted, .empty, .offplatform] {
                    let count = page.rawChecks.count { $0.state == state }
                    if count > 0 { states.append("\(count) \(state)") }
                }
                if !states.isEmpty { parts.append("Checks: " + states.joined(separator: ", ")) }
            }
            if let statement = page.placement?.statement {
                if !statement.platforms.isEmpty {
                    parts.append("Platforms: " + statement.platforms.joined(separator: ", "))
                }
                if let embedded = statement.embeddedTarget, !embedded.isEmpty {
                    parts.append("Embedded: " + embedded)
                }
                if let organization = statement.organization, !organization.isEmpty {
                    parts.append("Organization: " + organization)
                }
                if let layer = statement.layer {
                    parts.append("Platform package, layer " + layer.rawValue)
                }
                if let proof = statement.proof {
                    parts.append("Upstream tests: \(Swift.Int(clamping: proof.passing)) of \(Swift.Int(clamping: proof.tests)) pass")
                }
            }
            self = parts
        }
    }

    extension Census.HTML.Entry: HTML.View {
        public var body: some HTML.View {
            if let description = entry.description {
                HTML.p { description }.class(HTML.Site.Class.lead)
                HTML.p { summary }
            } else {
                HTML.p { summary }.class(HTML.Site.Class.lead)
            }
            if !facts.isEmpty {
                HTML.p { facts.joined(separator: " · ") }.class(HTML.Site.Class.soft)
            }
            HTML.p {
                HTML.a(href: .init(value: source)) { words.sourceOnGithub }
                " · "
                HTML.a(href: .init(value: source + "#readme")) { words.readme }
                " · "
                HTML.a(href: .init(value: Census.Pages.Page.interface(entry.repository).address)) { words.interface }
                " · "
                HTML.a(href: .init(value: Census.Pages.Page.coverage(entry.repository).address)) { words.coverage }
                " · "
                HTML.a(href: .init(value: Census.Pages.Page.conformances(entry.repository).address)) { words.conformances }
                " · "
                HTML.a(href: .init(value: Census.Pages.Page.unused(entry.repository).address)) { words.unusedNames }
                " · "
                HTML.a(href: .init(value: Census.Pages.address(worklist: entry.repository))) { words.workList }
            }
            if let example {
                HTML.h2 { words.example }
                HTML.Site.Code(example.text, lines: example.lines, copy: words.copy)
            }
            if let swap, let upstream = placement?.statement.upstream {
                HTML.h2 { words.swapItIn }
                HTML.p { words.swapHolds(Self.source(of: upstream)) }
                HTML.Site.Code(swap)
            }
            if entry.class != .fork {
                HTML.h2 { words.useIt }
                HTML.Site.Code(dependency, copy: words.copy)
            }
            if let licence {
                HTML.h2 { words.licence }
                HTML.p {
                    licence.text
                    " "
                    HTML.a(href: .init(value: licence.address)) { licence.label }
                    "."
                }
            }
            if entry.class != .fork { relations }
            HTML.h2 { words.checks }
            checks
            HTML.h2 { words.lint }
            lint
        }

        /// What the package vends, takes and is taken by, which the catalogue holds for its own packages alone.
        @HTML.Builder var relations: some HTML.View {
            HTML.h2 { words.products }
            if entry.products.isEmpty {
                HTML.p { words.itVendsNoLibraryProduct }
            } else {
                HTML.ul { entry.products.map { product in HTML.li { product } } }
            }
            HTML.h2 { words.dependsOn }
            if entry.takes.isEmpty {
                HTML.p { words.noOtherPackageOfTheCatalogue }
            } else {
                HTML.ul {
                    Self.links(entry.takes).map { link in
                        HTML.li { HTML.a(href: .init(value: link.address)) { link.label } }
                    }
                }
            }
            HTML.h2 { words.usedBy }
            if entry.taken.isEmpty {
                HTML.p { words.noOtherPackageOfTheCatalogue }
            } else {
                HTML.ul {
                    Self.links(entry.taken).map { link in
                        HTML.li { HTML.a(href: .init(value: link.address)) { link.label } }
                    }
                }
            }
        }
    }
#endif
