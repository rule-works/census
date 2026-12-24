#if Site
    public import Byte
    public import Census
    import JSON

    extension Census.Interface.Matches {
        public struct Chunks: Swift.Sendable {
            let answer: Census.Interface.Matches

            public init(_ answer: Census.Interface.Matches) {
                self.answer = answer
            }
        }
    }

    extension Census.Interface.Matches.Chunks: Swift.AsyncSequence {
        public typealias Element = [Byte]

        public func makeAsyncIterator() -> Iterator {
            Iterator(answer: answer)
        }
    }

    extension Census.Interface.Matches.Chunks {
        static let size = 200

        static func part(of answer: Census.Interface.Matches, from start: Swift.Int) -> (bytes: [Byte], end: Swift.Int) {
            let end = Swift.min(start + size, answer.matches.count)
            var text = start == 0 ? "{\"words\":\(JSON.array(answer.words.map(JSON.string)).serialize()),\"matches\":[" : ""
            for index in start..<end {
                if index > 0 { text += "," }
                text += answer.matches[index].json.serialize()
            }
            if end == answer.matches.count { text += "],\"left\":\(answer.left.json.serialize())}" }
            return ([Byte](utf8: text), end)
        }
    }
#endif
