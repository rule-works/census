public import GitHub_API

extension Census.Growth {
    public struct Issue: Hashable, Sendable {
        public let issue: Census.Exception.Issue
        public let state: GitHub.Issue.State?

        public init(_ issue: Census.Exception.Issue, state: GitHub.Issue.State?) {
            self.issue = issue
            self.state = state
        }
    }
}
