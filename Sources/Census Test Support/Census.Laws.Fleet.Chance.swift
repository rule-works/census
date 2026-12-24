#if Store && Rules
    import Census
    import Git
    import Package
    import Path
    import Tagged
    import Text
    import Time

    extension Census.Laws.Fleet {
        struct Chance {
            private var state: UInt64

            init(_ seed: Swift.Int) { state = UInt64(seed) &* 0x9E37_79B9_7F4A_7C15 &+ 0x1234_5678_9ABC_DEF1 }

            mutating func below(_ bound: Swift.Int) -> Swift.Int {
                state ^= state << 13
                state ^= state >> 7
                state ^= state << 17
                return Swift.Int(state >> 33) % Swift.max(1, bound)
            }

            mutating func one(in bound: Swift.Int) -> Bool { below(bound) == 0 }
        }
    }
#endif
