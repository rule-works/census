public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Allocation {
    @Coded
    public struct Growth: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let target: String
        public let call: String
        public let size: Cardinal
        public let small: Amounts
        public let large: Amounts
        public let grows: Class
        public let budget: Cardinal?
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            target: String,
            call: String,
            size: Cardinal,
            small: Amounts,
            large: Amounts,
            grows: Class? = nil,
            budget: Cardinal? = nil,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.head = head
            self.target = target
            self.call = call
            self.size = size
            self.small = small
            self.large = large
            self.grows = grows ?? Self.grows(small: small, large: large)
            self.budget = budget
            self.run = run
            self.at = at
        }
    }
}

extension Census.Allocation.Growth: JSON.Coded {}

extension Census.Allocation.Growth {
    public var exceeds: Bool { budget.map { large.bytes > $0 } ?? false }
}

extension Census.Allocation.Growth {
    public static let floor = Amounts(calls: 8, bytes: 512)

    static func grows(small: Amounts, large: Amounts) -> Class {
        let classes = [
            Class(small: small.calls, large: large.calls, floor: floor.calls),
            Class(small: small.bytes, large: large.bytes, floor: floor.bytes),
        ]
        return Class.allCases.last(where: classes.contains) ?? .constant
    }
}
