#if HTML
    public import Census
    public import Census_Words
    import Census_Routing
    import Git
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Ready: Sendable {
            let summary: Swift.String
            let table: Table
            let interface: Swift.String?
            let breaking: [Swift.String]

            public init(_ ready: [Census.Readiness], words: Census.Words = .english) {
                summary =
                    Swift.String(ready.count(where: \.isReady)) + " of " + Swift.String(ready.count)
                    + " repositories are ready: at the head the census read last, their lint finds nothing, every platform check, allocations and validate passed for the exact inputs they have now, and every package beneath them is ready. A repository whose inputs changed is rechecking until its checks ran again; no result of older inputs counts. A check passes when it passed, only builds and says why, or does not apply: empty, off platform, or excepted while an exception whose issue is open excepts it. A green build or test without a test count or a reason is not measured."
                let changes = ready.count == 1 ? ready[0].changes : nil
                let since = ready.first?.tag.map { "since the tag " + $0.name } ?? "in the last 14 days"
                breaking = (changes ?? []).filter(\.isBreaking).map(\.description)
                interface = changes.map { changes in
                    let count = changes.count(where: \.isBreaking)
                    let broken = count == 0 ? "no breaking changes" : count == 1 ? "1 breaking change" : Swift.String(count) + " breaking changes"
                    return "The public interface " + since + ": " + broken + " and " + Swift.String(changes.count - count) + " others."
                }
                table = Table(
                    heads: [words.repositoryLabel, words.state, words.head, words.missing, words.beneathNotReady, words.lastReady, words.exceptions],
                    rows: ready.map { readiness in
                        Row(
                            cells: [
                                readiness.repository.underlying, readiness.state.rawValue, readiness.head?.description ?? "",
                                readiness.missing.joined(separator: "; "),
                                readiness.beneath.map(\.underlying).joined(separator: ", "),
                                readiness.readied.map { "\($0)" } ?? "",
                                readiness.exceptions.map { "\($0.exception.kind): \($0.exception.issue) (\($0.state.map { "\($0)" } ?? "not read"))" }
                                    .joined(separator: "; "),
                            ],
                            link: (0, Census.Pages.address(worklist: readiness.repository))
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Ready: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            table
            if let interface { HTML.p { interface } }
            if !breaking.isEmpty {
                HTML.ul {
                    breaking.map { change in HTML.li { change } }
                }
            }
        }
    }
#endif
