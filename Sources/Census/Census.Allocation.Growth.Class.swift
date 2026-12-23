public import Cardinal
public import JSON

extension Census.Allocation.Growth {
    // UNFROZEN: How the memory of a call grows with its input; a finer measurement gains a case.
    public enum Class: String, CaseIterable, Hashable, Sendable {
        case constant
        case linear
        case superlinear = "more than linear"
    }
}

extension Census.Allocation.Growth.Class: CustomStringConvertible {
    public var description: String { rawValue }
}

extension Census.Allocation.Growth.Class: LosslessStringConvertible {
    public init?(_ description: String) {
        self.init(rawValue: description)
    }
}

extension Census.Allocation.Growth.Class: JSON.Coded {}

extension Census.Allocation.Growth.Class {
    public init(small: Cardinal, large: Cardinal, floor: Cardinal) {
        let base = max(UInt(small), UInt(floor))
        let grown = UInt(large)
        self =
            if grown <= base + base / 4 {
                .constant
            } else if grown <= base * 2 + base / 2 {
                .linear
            } else {
                .superlinear
            }
    }
}
