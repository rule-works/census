#if Refresh
    public import Census
    public import Git
    import Product_Macro

    extension Census.Sweep.Demand {
        @Memberwise
        public struct Workflow: Swift.Hashable, Swift.Sendable {
            public let file: Git.Path
            public let kinds: [Census.Check.Kind]
            public let only: Swift.Bool
        }
    }
#endif
