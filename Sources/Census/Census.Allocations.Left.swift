public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Allocations {
    @Coded
    @Memberwise
    public struct Left: Hashable, Sendable {
        @Default(0) public let counts: Cardinal
        @Default(0) public let uncounted: Cardinal
        @Default(0) public let hops: Cardinal
        @Default(0) public let hidden: Cardinal
        @Default(0) public let entries: Cardinal
        @Default(0) public let growth: Cardinal
        @Default(0) public let unsized: Cardinal
        @Default(0) public let requests: Cardinal
        @Default(0) public let unmade: Cardinal
        @Default(0) public let reasons: Cardinal
        @Default(0) public let unsizedReasons: Cardinal
        @Default(0) public let unmadeReasons: Cardinal
    }
}

extension Census.Allocations.Left {
    public static var zero: Self { .init() }
}

extension Census.Allocations.Left: JSON.Coded {}
