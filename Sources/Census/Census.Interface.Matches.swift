public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Interface {
    @Coded
    @Memberwise
    public struct Matches: Hashable, Sendable {
        public let words: [String]
        public let matches: [Match]
        public let left: Cardinal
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
