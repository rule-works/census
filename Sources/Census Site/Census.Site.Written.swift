#if Site
    public import Census

    extension Census.Site {
        public struct Written: Swift.Sendable {
            public let head: Answer
            public let chunks: Census.Interface.Matches.Chunks
        }
    }
#endif
