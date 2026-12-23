extension Census.Copy {
    public struct Body: Hashable, Sendable {
        public let shape: Census.Member.Digest
        public let words: [String]
    }

    public var body: Body { .init(shape: digest, words: words) }

    public func differences(from other: Self) -> [String] {
        guard !words.isEmpty, words.count == other.words.count else { return [] }
        var named: [String] = []
        for (own, theirs) in zip(words, other.words) where own != theirs {
            let difference = "\(Self.shown(own)) against \(Self.shown(theirs))"
            if !named.contains(difference) { named.append(difference) }
        }
        return named
    }

    static func shown(_ word: String) -> String {
        word == "=" ? "a name bound here" : word.hasPrefix("\"") ? word : "`\(word)`"
    }
}
