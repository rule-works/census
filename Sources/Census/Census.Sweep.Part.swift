extension Census.Sweep {
    public enum Part: Hashable, Sendable {
        case result(Census.Result)
        case lint(Census.Repository.ID, [Census.Lint], [Census.Lint.Count], [Census.Lint.Site]?)
        case check(Census.Check)
        case allocations(
            Census.Repository.ID,
            [Census.Allocation.Count],
            [Census.Allocation.Uncounted],
            growth: [Census.Allocation.Growth],
            unsized: [Census.Allocation.Uncounted]
        )
        case hops(Census.Repository.ID, [Census.Hop.Count])
        case hidden(Census.Repository.ID, [Census.Hidden.Count], [Census.Hidden.Entry])
        case loosenings(Census.Repository.ID, [Census.Loosening])
        case measures(Census.Repository.ID, [Census.Measure])
        case measured(Census.Measured)
        case left(Census.Repository.ID)
    }
}

extension Census.Sweep.Part {
    public var repository: Census.Repository.ID {
        switch self {
        case .result(let result): result.repository
        case .lint(let repository, _, _, _): repository
        case .check(let check): check.repository
        case .allocations(let repository, _, _, _, _): repository
        case .hops(let repository, _): repository
        case .hidden(let repository, _, _): repository
        case .loosenings(let repository, _): repository
        case .measures(let repository, _): repository
        case .measured(let measured): measured.repository
        case .left(let repository): repository
        }
    }
}
