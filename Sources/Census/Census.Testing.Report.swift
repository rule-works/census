public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Testing {
    // UNFROZEN: A record of fields still being designed.
    @Coded
    public struct Report: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let heads: [Head]
        public let copies: [Copy]
        public let unread: [Census.Repository.ID]

        public init(repository: Census.Repository.ID, heads: [Head], copies: [Copy], unread: [Census.Repository.ID]) {
            self.repository = repository
            self.heads = heads
            self.copies = copies
            self.unread = unread
        }
    }
}

extension Census.Testing.Report {
    public static var bound: Cardinal { 20 }
}

extension Census.Testing.Report: JSON.Coded {}
