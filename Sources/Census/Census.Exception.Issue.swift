public import GitHub_API
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
import Tagged

extension Census.Exception {
    @Coded
    @Memberwise
    public struct Issue: Hashable, Sendable {
        public let repository: GitHub.API.Repository.Slug
        public let number: GitHub.API.Issue.Number
    }
}

extension Census.Exception.Issue: LosslessStringConvertible {
    public init?(_ description: String) {
        guard let hash = description.lastIndex(of: "#") else { return nil }
        guard
            let repository = GitHub.API.Repository.Slug(String(description[..<hash])),
            let number = Int(description[description.index(after: hash)...]),
            number > 0
        else { return nil }
        self.init(repository: repository, number: .init(number))
    }

    public var description: String { "\(repository)#\(number.underlying)" }
}

extension Census.Exception.Issue: JSON.Coded {}
