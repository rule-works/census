#if Site
    public import Byte
    public import Census

    extension Census.Interface.Matches.Chunks {
        public struct Iterator {
            let answer: Census.Interface.Matches
            var written: Swift.Int?

            init(answer: Census.Interface.Matches) {
                self.answer = answer
            }
        }
    }

    extension Census.Interface.Matches.Chunks.Iterator: Swift.AsyncIteratorProtocol {
        public mutating func next() async -> [Byte]? {
            guard written != answer.matches.count else { return nil }
            let part = Census.Interface.Matches.Chunks.part(of: answer, from: written ?? 0)
            written = part.end
            return part.bytes
        }
    }
#endif
