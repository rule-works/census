public import GitHub

extension Census {
    public struct Writing: Swift.Sendable {
        public typealias State =
            @Sendable (
                _ changes: [(GitHub.Repository.Slug, Census.Repository.Statement.Change)],
                _ placing: [Census.Placement.Change],
                _ renames: [Census.Placement.Rename]
            ) async throws(Census.Writing.Fault) -> Swift.Result<Swift.Int, Census.Repository.Statement.Refusal>

        public typealias Judge = @Sendable ([Census.Verdict]) async throws(Census.Writing.Fault) -> Swift.Int

        public let state: State
        public let judge: Judge

        public init(state: @escaping State, judge: @escaping Judge) {
            self.state = state
            self.judge = judge
        }
    }
}
