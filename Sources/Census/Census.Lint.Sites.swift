public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census.Lint {
    @Coded
    public struct Sites: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID?
        public let at: Time.Instant?
        public let kept: [Kept]
        public let sites: [Census.Lint.Site]
        public let left: Cardinal

        public init(
            repository: Census.Repository.ID,
            head: Git.Object.ID?,
            at: Time.Instant?,
            kept: [Kept],
            sites: [Census.Lint.Site],
            left: Cardinal
        ) {
            self.repository = repository
            self.head = head
            self.at = at
            self.kept = kept
            self.sites = sites
            self.left = left
        }
    }
}

extension Census.Lint.Sites {
    public static let bound: Cardinal = 100

    public static let most: Cardinal = 200
}

extension Census.Lint.Sites: JSON.Coded {}
