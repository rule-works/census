public import GitHub_API
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Exception {
    @Coded
    @Memberwise
    public struct Held: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let exception: Census.Exception
        public let state: GitHub.API.Issue.State?
    }
}

extension Census.Exception.Held {
    public var isOpen: Bool { state == .open }
}

extension Array where Element == Census.Exception.Held {
    public func excepts(_ repository: Census.Repository.ID, from kind: Census.Check.Kind) -> Bool {
        excepting(repository, from: kind) != nil
    }

    public func excepting(_ repository: Census.Repository.ID, from kind: Census.Check.Kind) -> Census.Exception.Held? {
        let key = repository.underlying.lowercased()
        return first { $0.isOpen && $0.exception.kind == kind && $0.repository.underlying.lowercased() == key }
    }
}

extension Census.Exception.Held: JSON.Coded {}
