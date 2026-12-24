public import Cardinal
public import GitHub_API
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
import Tagged

extension Census {
    @Coded
    @Memberwise
    public struct Placement: Hashable, Sendable {
        public let repository: GitHub.API.Repository.Slug
        public let visibility: GitHub.API.Repository.Visibility
        public let archived: Bool
        @Default(nil) public let description: String?
        @Default(Census.Repository.Statement()) public let statement: Census.Repository.Statement
        @Default(nil) public let depth: Cardinal?
        @Default(nil) public let id: Int?
        @Default(nil) public let computed: Census.Repository.Class?
    }
}

extension Census.Placement {
    public func at(_ entry: Census.Catalogue.Entry?) -> Self { Self.at(self, entry) }

    public var `class`: Census.Repository.Class? { Census.Repository.Class(placement: self) }

    static func at(_ placement: Self, _ entry: Census.Catalogue.Entry?) -> Self {
        .init(
            repository: placement.repository,
            visibility: placement.visibility,
            archived: placement.archived,
            description: placement.description,
            statement: placement.statement,
            depth: entry?.depth,
            id: placement.id,
            computed: entry?.computed
        )
    }
}

extension Census.Repository.Class {
    init?(placement: Census.Placement) {
        guard let found = placement.statement.class ?? placement.computed else { return nil }
        self = found
    }
}

extension Census.Placement {
    public var organization: GitHub.API.Owner.Login { Self.organization(of: self) }

    public var isFound: Bool { Self.isFound(self) }

    public func belongs(in organization: GitHub.API.Owner.Login) -> Bool { Self.belongs(self, in: organization) }

    static func organization(of placement: Self) -> GitHub.API.Owner.Login {
        if let stated = placement.statement.organization, !stated.isEmpty { return GitHub.API.Owner.Login(stated) }
        let slug = "\(placement.repository)"
        return GitHub.API.Owner.Login(slug.split(separator: "/").first.map(String.init) ?? slug)
    }

    static func isFound(_ placement: Self) -> Bool {
        guard !placement.archived else { return false }
        guard let stated = placement.class else { return true }
        return stated == .fork || Census.Repository.Class.libraries.contains(stated)
    }

    static func belongs(_ placement: Self, in organization: GitHub.API.Owner.Login) -> Bool {
        placement.isFound && placement.organization.underlying.lowercased() == organization.underlying.lowercased()
    }
}

extension Census.Placement: JSON.Coded {}

extension Census.Placement {
    public init(_ event: GitHub.API.Webhook.Repository) {
        self.init(
            repository: event.slug,
            visibility: event.visibility,
            archived: event.archived,
            description: event.description,
            id: Int(clamping: event.id.underlying)
        )
    }

    public init(_ metadata: GitHub.API.Repository.Metadata) {
        self.init(
            repository: metadata.slug,
            visibility: metadata.visibility,
            archived: metadata.isArchived,
            description: metadata.description.flatMap { $0.isEmpty ? nil : $0 },
            id: Int(clamping: metadata.id.underlying)
        )
    }
}
