public import JSON

extension Census {
    public struct RFC: Hashable, Sendable {
        public let number: Int

        public init(_ number: Int) {
            self.number = number
        }
    }
}

extension Census.RFC: RawRepresentable {
    public init?(rawValue: String) {
        guard rawValue.uppercased().hasPrefix("RFC") else { return nil }
        let digits = rawValue.dropFirst(3).drop { $0 == " " }
        guard digits.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(digits), number > 0 else { return nil }
        self.init(number)
    }

    public var rawValue: String { "RFC \(number)" }
}

extension Census.RFC: Comparable {
    public static func < (first: Self, second: Self) -> Bool { first.number < second.number }
}

extension Census.RFC: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.RFC: JSON.Coded {}
