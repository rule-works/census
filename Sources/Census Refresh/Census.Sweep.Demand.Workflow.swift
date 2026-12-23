#if Refresh
    public import Census
    import Product_Macro

    extension Census.Sweep.Demand {
        @Memberwise
        public struct Workflow: Swift.Hashable, Swift.Sendable {
            public let file: Swift.String
            public let kinds: [Census.Check.Kind]
            public let only: Swift.Bool
        }
    }
#endif
