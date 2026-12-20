public import Cardinal
public import JSON
import JSON_Macros

extension Census.Interface {
    @Coded
    public struct Matches: Hashable, Sendable {
        public let words: [String]
        public let matches: [Match]
        public let left: Cardinal

        public init(words: [String], matches: [Match], left: Cardinal) {
            self.words = words
            self.matches = matches
            self.left = left
        }
    }
}

extension Census.Interface.Matches {
    public static let bound: Cardinal = 50

    public static func words(of text: String) -> [String] {
        var seen: Set<String> = []
        return text.split(whereSeparator: \.isWhitespace).map { $0.lowercased() }.filter { seen.insert($0).inserted }
    }
}

extension Census.Interface.Matches: JSON.Coded {}
