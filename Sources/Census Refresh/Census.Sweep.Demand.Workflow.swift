#if Refresh
    public import Census

    extension Census.Sweep.Demand {
        public struct Workflow: Swift.Hashable, Swift.Sendable {
            public let file: Swift.String
            public let kinds: [Census.Check.Kind]
            public let only: Swift.Bool

            public init(file: Swift.String, kinds: [Census.Check.Kind], only: Swift.Bool) {
                self.file = file
                self.kinds = kinds
                self.only = only
            }
        }
    }
#endif
