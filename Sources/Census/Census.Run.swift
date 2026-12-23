public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Tagged
public import Time

extension Census {
    @Coded
    @Memberwise
    public struct Run: Hashable, Sendable {
        public let id: ID
        public let name: String
        public let at: Time.Instant
    }
}

extension Census.Run {
    public typealias ID = Tagged<Census.Run, Int>
}

extension Census.Run: JSON.Coded {}
