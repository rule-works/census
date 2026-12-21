public import Cardinal
public import GitHub
public import JSON
import JSON_Macros
import JSON_Tagged

extension Census {
    @Coded
    public struct Placement: Hashable, Sendable {
        public let repository: GitHub.Repository.Slug
        public let visibility: GitHub.Repository.Visibility
        public let archived: Bool
        public let description: String?
        public let statement: Census.Repository.Statement
        public let depth: Cardinal?
        public let id: Int?

        public init(
            repository: GitHub.Repository.Slug,
            visibility: GitHub.Repository.Visibility,
            archived: Bool,
            description: String? = nil,
            statement: Census.Repository.Statement = .init(),
            depth: Cardinal? = nil,
            id: Int? = nil
        ) {
            self.repository = repository
            self.visibility = visibility
            self.archived = archived
            self.description = description
            self.statement = statement
            self.depth = depth
            self.id = id
        }
    }
}

extension Census.Placement {
    public func at(depth: Cardinal?) -> Self { Self.at(self, depth: depth) }

    public var `class`: Census.Repository.Class? { Census.Repository.Class(placement: self) }

    static func at(_ placement: Self, depth: Cardinal?) -> Self {
        .init(
            repository: placement.repository,
            visibility: placement.visibility,
            archived: placement.archived,
            description: placement.description,
            statement: placement.statement,
            depth: depth,
            id: placement.id
        )
    }
}

extension Census.Repository.Class {
    init?(placement: Census.Placement) {
        guard let stated = placement.statement.class else { return nil }
        self = stated
    }
}

extension Census.Placement {
    public var organization: GitHub.Owner.Login { Self.organization(of: self) }

    public var isFound: Bool { Self.isFound(self) }

    public func belongs(in organization: GitHub.Owner.Login) -> Bool { Self.belongs(self, in: organization) }

    static func organization(of placement: Self) -> GitHub.Owner.Login {
        if let stated = placement.statement.organization, !stated.isEmpty { return GitHub.Owner.Login(stated) }
        let slug = "\(placement.repository)"
        return GitHub.Owner.Login(slug.split(separator: "/").first.map(String.init) ?? slug)
    }

    static func isFound(_ placement: Self) -> Bool {
        guard !placement.archived else { return false }
        guard let stated = placement.class else { return true }
        return stated == .fork || Census.Repository.Class.libraries.contains(stated)
    }

    static func belongs(_ placement: Self, in organization: GitHub.Owner.Login) -> Bool {
        placement.isFound && placement.organization.underlying.lowercased() == organization.underlying.lowercased()
    }
}

extension Census.Placement {
    public var family: String? { Self.family(of: self) }

    public var stated: String? { Self.stated(of: self) }

    static func stated(of placement: Self) -> String? {
        var bare = placement.statement
        bare.readme = nil
        let unstated = Self(
            repository: placement.repository,
            visibility: placement.visibility,
            archived: placement.archived,
            description: placement.description,
            statement: bare,
            depth: placement.depth,
            id: placement.id
        )
        return placement.statement.readme == Self.family(of: unstated) ? nil : placement.statement.readme
    }

    static func family(of placement: Self) -> String? {
        if let stated = placement.statement.readme, !stated.isEmpty { return stated }
        guard !placement.archived, placement.statement.upstream == nil else { return nil }
        guard let stated = placement.class else { return "E" }
        return Census.Repository.Class.libraries.contains(stated) ? "E" : nil
    }
}

extension Census.Placement: JSON.Coded {}
