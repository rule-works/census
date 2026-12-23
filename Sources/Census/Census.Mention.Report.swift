public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Mention {
    @Coded
    public struct Report: Hashable, Sendable {
        public let module: String
        public let name: String
        public let declaring: [Census.Repository.ID]
        public let uses: [Use]
        public let left: Cardinal
        public let unread: [Census.Repository.ID]

        public init(
            module: String,
            name: String,
            declaring: [Census.Repository.ID],
            uses: [Use],
            left: Cardinal,
            unread: [Census.Repository.ID]
        ) {
            self.module = module
            self.name = name
            self.declaring = declaring
            self.uses = uses
            self.left = left
            self.unread = unread
        }
    }
}

extension Census.Mention.Report {
    public static let bound: Cardinal = 200

    public static let most: Cardinal = 1_000
}

extension Census.Mention.Report: JSON.Coded {}
