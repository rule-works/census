public import GitHub_API
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Statements {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Launch: Hashable, Sendable {
        public let repository: GitHub.API.Repository.Slug
        public let launched: Bool
        public let at: Time.Instant?
    }
}

extension Census.Statements.Launch: JSON.Coded {}
