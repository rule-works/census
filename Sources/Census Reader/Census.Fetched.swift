#if Reader
    public import Census
    public import Git
    public import GitHub_API
    import Product_Macro

    extension Census {
        @Memberwise
        public struct Fetched: Swift.Hashable, Swift.Sendable {
            public let repository: GitHub.Repository.Slug
            public let head: Git.Object.ID
            public let change: Change
        }
    }
#endif
