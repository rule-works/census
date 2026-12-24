#if Reader
    internal import Census
    internal import Package_Graph_Syntax

    extension Census.Reader {
        struct Facts: Sendable {
            var lines: Swift.Int = 0
            var imports: [Census.Import] = []
            var declarations: [Census.Declaration] = []
            var extensions: [Census.Extension] = []
            var references: [Census.Reference] = []
            var members: [Census.Member] = []
            var locks: [Census.Lock] = []
            var uses: [Census.Member.Use] = []
            var quoted: Swift.Set<Swift.String> = []
            var bare: Swift.Set<Swift.String> = []
            var calls: [Census.Member.Call] = []
            var values: [Census.Member.Call] = []
            var qualified: [Census.Reader.Qualified] = []
            var passages: [Census.Passage] = []
            var mentions: [Census.Mention] = []
            var gate: Package.Trait.Gate = .none
            var conditions: Swift.Set<Swift.String> = []
        }
    }

    extension Census.Reader.Facts {
        init(fixture read: Self) {
            var facts = read
            facts.members = []
            facts.calls = []
            facts.values = []
            facts.locks = []
            facts.passages = []
            facts.references = read.references.map {
                .init(package: $0.package, target: $0.target, written: $0.written, position: $0.position, isGeneric: $0.isGeneric)
            }
            self = facts
        }
    }
#endif
