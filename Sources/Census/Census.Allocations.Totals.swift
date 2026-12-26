public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Allocations {
    @Coded
    @Memberwise
    public struct Totals: Hashable, Sendable {
        @Default(0) public let counted: Cardinal
        @Default(0) public let held: Cardinal
        @Default(0) public let uncounted: Cardinal
        @Default(0) public let measured: Cardinal
        @Default(0) public let superlinear: Cardinal
        @Default(0) public let requests: Cardinal
        @Default(0) public let superlinearRequests: Cardinal
        @Default(0) public let exceeding: Cardinal
    }
}

extension Census.Allocations.Totals {
    public static var zero: Self { .init() }
}

extension Census.Allocations.Totals: JSON.Coded {}
