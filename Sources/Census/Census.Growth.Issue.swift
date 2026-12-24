public import GitHub_API

extension Census.Growth {
    public struct Issue: Hashable, Sendable {
        public let issue: Census.Exception.Issue
        public let state: GitHub.API.Issue.State?

        public init(_ issue: Census.Exception.Issue, state: GitHub.API.Issue.State?) {
            self.issue = issue
            self.state = state
        }
    }
}
