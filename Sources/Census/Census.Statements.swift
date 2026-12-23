public import Interface
public import JSON
import JSON_Macros

extension Census {
    // UNFROZEN: A witness of the writes; gains a field for each new write.
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable", "JSON.Coded"], inputAttributes: "@Coded")
    public struct Statements: Statements.Interface, Sendable {
        public protocol Interface {
            func state(repositories: [Census.Statements.Repository]) async throws(Census.Statements.Refusal) -> Census.Statements.Stated
            func judge(verdicts: [Census.Statements.Verdict]) async throws(Census.Statements.Refusal) -> Census.Statements.Stated
        }
    }
}

extension Census.Statements.Refusal.Kind: JSON.Coded {}
