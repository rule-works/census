public import JSON
import JSON_Macros
import Product_Macro

extension Census.Statements {
    @Coded
    @Memberwise
    public struct Exception: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let issue: String
        public let who: String
    }
}

extension Census.Statements.Exception: JSON.Coded {}

extension Census.Exception {
    public init(_ stated: Census.Statements.Exception, of repository: some CustomStringConvertible) throws(Census.Statements.Refusal) {
        guard let issue = Issue(stated.issue) else {
            throw .init("\(repository) states an exception whose issue is no owner/name#number")
        }
        guard !stated.who.isEmpty else { throw .init("\(repository) states an exception that does not say who states it") }
        self.init(kind: stated.kind, issue: issue, who: stated.who)
    }
}
