#if Refresh
    public import Census

    extension Census.Sweep.Demand {
        public struct Passed: Swift.Equatable, Swift.Sendable {
            public var started: [Swift.String: [Swift.String]] = [:]
            public var running: [Swift.String] = []
            public var unstartable: [Swift.String: [Swift.String]] = [:]
            public var candidates: Swift.Int = 0
            public var originals: [Swift.String: [Swift.String]] = [:]
        }
    }
#endif
