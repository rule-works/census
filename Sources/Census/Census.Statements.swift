public import GitHub_API
public import Interface
public import JSON
import JSON_Macros
import JSON_Tagged

extension Census {
    // UNFROZEN: A witness of what a signed-in caller states and asks of it; gains a field for each new one.
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable", "JSON.Coded"], inputAttributes: "@Coded")
    public struct Statements: Statements.Interface, Sendable {
        public protocol Interface {
            func state(repositories: [Census.Statements.Repository]) async throws(Census.Statements.Refusal) -> Census.Statements.Stated
            func judge(verdicts: [Census.Statements.Verdict]) async throws(Census.Statements.Refusal) -> Census.Statements.Stated
            func launched(repository: GitHub.API.Repository.Slug) async throws(Census.Statements.Refusal) -> Census.Statements.Launch
        }
    }
}

extension Census.Statements.Refusal.Kind: JSON.Coded {}
