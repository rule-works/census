public import JSON
import JSON_Macros

extension Census {
    @Coded
    public struct Allocations: Hashable, Sendable {
        public let counts: [Census.Allocation.Count]
        public let uncounted: [Census.Allocation.Uncounted]
        public let hops: [Census.Hop.Count]
        public let hidden: [Census.Hidden.Count]
        public let entries: [Census.Hidden.Entry]
        public let growth: [Census.Allocation.Growth]
        public let unsized: [Census.Allocation.Uncounted]
        public let requests: [Census.Allocation.Growth]
        public let unmade: [Census.Allocation.Uncounted]

        public init(
            counts: [Census.Allocation.Count],
            uncounted: [Census.Allocation.Uncounted],
            hops: [Census.Hop.Count] = [],
            hidden: [Census.Hidden.Count] = [],
            entries: [Census.Hidden.Entry] = [],
            growth: [Census.Allocation.Growth] = [],
            unsized: [Census.Allocation.Uncounted] = [],
            requests: [Census.Allocation.Growth] = [],
            unmade: [Census.Allocation.Uncounted] = []
        ) {
            self.counts = counts
            self.uncounted = uncounted
            self.hops = hops
            self.hidden = hidden
            self.entries = entries
            self.growth = growth
            self.unsized = unsized
            self.requests = requests
            self.unmade = unmade
        }
    }
}

extension Census.Allocations: JSON.Coded {}
