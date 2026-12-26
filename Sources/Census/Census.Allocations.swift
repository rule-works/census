public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Allocations: Hashable, Sendable {
        public let counts: [Census.Allocation.Count]
        public let uncounted: [Census.Allocation.Uncounted]
        @Default([]) public let hops: [Census.Hop.Count]
        @Default([]) public let hidden: [Census.Hidden.Count]
        @Default([]) public let entries: [Census.Hidden.Entry]
        @Default([]) public let growth: [Census.Allocation.Growth]
        @Default([]) public let unsized: [Census.Allocation.Uncounted]
        @Default([]) public let requests: [Census.Allocation.Growth]
        @Default([]) public let unmade: [Census.Allocation.Uncounted]
        @Default(Census.Allocations.Totals.zero) public let totals: Census.Allocations.Totals
        @Default([]) public let repositories: [Census.Allocations.Summary]
        @Default([]) public let reasons: [Census.Allocations.Reason]
        @Default([]) public let unsizedReasons: [Census.Allocations.Reason]
        @Default([]) public let unmadeReasons: [Census.Allocations.Reason]
        @Default(Census.Allocations.Left.zero) public let left: Census.Allocations.Left
    }
}

extension Census.Allocations {
    public static let bound: Cardinal = 100

    public static let most: Cardinal = 200
}

extension Census.Allocations: JSON.Coded {}
