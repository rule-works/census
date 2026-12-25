public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census.Catalogue {
    @Coded
    @Memberwise
    public struct Entry: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let `class`: Census.Repository.Class?
        @Default(nil) public let computed: Census.Repository.Class?
        @Default(0) public let depth: Cardinal
        @Default(nil) public let description: String?
        @Default([]) public let platforms: [String]
        @Default(nil) public let embeddedTarget: String?
        @Default([]) public let products: [String]
        @Default([]) public let takes: [Census.Repository.ID]
        @Default([]) public let taken: [Census.Repository.ID]
    }
}

extension Census.Catalogue.Entry {
    public var name: String { String(name: self) }

    public static func supports(_ entry: Self, platform: Census.Catalogue.Platform) -> Bool {
        let allows = entry.platforms.isEmpty || entry.platforms.contains(platform.rawValue)
        guard allows else { return false }
        guard platform == .embedded else { return true }
        return entry.class == .atom
            || !(entry.embeddedTarget ?? "").isEmpty
            || entry.platforms.contains(Census.Catalogue.Platform.embedded.rawValue)
    }

    public func supports(_ platform: Census.Catalogue.Platform) -> Bool {
        Self.supports(self, platform: platform)
    }
}

extension String {
    init(name entry: Census.Catalogue.Entry) {
        self = entry.repository.underlying.split(separator: "/").last.map(String.init) ?? entry.repository.underlying
    }
}

extension Census.Catalogue.Entry: JSON.Coded {}
