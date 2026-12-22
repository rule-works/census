#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Namesakes: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let atoms: Table
            let types: Table

            public init(_ namesakes: [Census.Namesake], words: Census.Words = .english) {
                self.words = words
                var counts: [(atom: Census.Repository.ID, types: Swift.Int, repositories: Swift.Set<Census.Repository.ID>)] = []
                for entry in namesakes {
                    if let last = counts.indices.last, counts[last].atom == entry.atom {
                        counts[last].types += 1
                        counts[last].repositories.insert(entry.repository)
                    } else {
                        counts.append((entry.atom, 1, [entry.repository]))
                    }
                }
                let declaring = Swift.Set(namesakes.map(\.repository)).count
                summary =
                    Swift.String(namesakes.count) + " types in " + Swift.String(declaring) + " repositories are named for "
                    + Swift.String(counts.count) + " atoms that their package does not take. "
                    + Swift.String(namesakes.count(where: \.sharesShape)) + " of them have the shape of a type of that atom. "
                    + Swift.String(namesakes.count { $0.verdict?.judgement == .duplicate }) + " are duplicates with a job, "
                    + Swift.String(namesakes.count { $0.verdict?.judgement == .different }) + " differ in meaning and "
                    + Swift.String(namesakes.count { $0.verdict == nil }) + " have no verdict yet."
                atoms = Table(
                    heads: [words.atom, words.types, words.repositories],
                    rows: counts.map { entry in
                        Row(
                            cells: [entry.atom.underlying, Swift.String(entry.types), Swift.String(entry.repositories.count)],
                            link: (0, Census.Pages.Page.namesakes(nil, entry.atom).address)
                        )
                    },
                    numbers: [1, 2]
                )
                types = Table(
                    heads: [words.atom, words.repositoryLabel, words.typeLabel, words.kindLabel, words.sameShape, words.verdict],
                    rows: namesakes.map { entry in
                        Row(
                            cells: [entry.atom.underlying, entry.repository.underlying, entry.path.description, entry.kind.rawValue, entry.sharesShape ? "yes" : "", Self.text(of: entry.verdict)],
                            link: (1, Census.Pages.address(worklist: entry.repository))
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Namesakes {
        static func text(of verdict: Census.Verdict?) -> Swift.String {
            guard let verdict else { return "" }
            let job = verdict.job.map { ", job " + Swift.String($0.underlying) } ?? ""
            let destination = verdict.destination.map { " to " + $0.underlying } ?? ""
            let issue = verdict.issue.map { ", " + $0.description } ?? ""
            let who = verdict.who.map { ", given by " + $0 } ?? ""
            return verdict.judgement.rawValue + destination + job + issue + who + ": " + verdict.reason
        }
    }

    extension Census.HTML.Namesakes: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            HTML.h2 { words.byAtom }
            atoms
            HTML.h2 { words.types }
            types
        }
    }
#endif
