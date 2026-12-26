public import Package
public import Path
public import Tagged
public import Text

extension Census {
    public struct Member: Hashable, Sendable {
        public let package: Census.Package.ID
        public let target: Package::Package.Target.Name
        public let owner: Census.Declaration.Path
        public let isInExtension: Bool
        public let kind: Kind
        public let name: String
        public let access: Census.Access
        public let isStatic: Bool
        public let isMutating: Bool
        public let isAsync: Bool
        public let thrown: String
        public let generics: [String]
        public let parameters: [String]
        public let names: [String]
        public let defaults: [String]
        public let result: String
        public let isStored: Bool
        public let hasLogic: Bool
        public let isWrittenOut: Bool
        public let isLiteral: Bool
        public let digest: Digest
        public let words: [String]
        public let condition: String
        public let file: Path
        public let line: Text.Line.Number
        public let lastLine: Text.Line.Number
        public let passes: String
        public let isSynthesizable: Bool?

        public init(
            package: Census.Package.ID,
            target: Package::Package.Target.Name,
            owner: Census.Declaration.Path,
            isInExtension: Bool = false,
            kind: Kind = .func,
            name: String,
            access: Census.Access = .public,
            isStatic: Bool = false,
            isMutating: Bool = false,
            isAsync: Bool = false,
            thrown: String = "",
            generics: [String] = [],
            parameters: [String] = [],
            names: [String]? = nil,
            defaults: [String]? = nil,
            result: String = "",
            isStored: Bool = false,
            hasLogic: Bool = false,
            isWrittenOut: Bool = false,
            isLiteral: Bool = false,
            digest: Digest = "",
            words: [String] = [],
            condition: String = "",
            file: Path,
            line: Text.Line.Number = 1,
            lastLine: Text.Line.Number? = nil,
            passes: String = "",
            isSynthesizable: Bool? = nil
        ) {
            self.passes = passes
            self.isSynthesizable = isSynthesizable
            self.package = package
            self.target = target
            self.owner = owner
            self.isInExtension = isInExtension
            self.kind = kind
            self.name = name
            self.access = access
            self.isStatic = isStatic
            self.isMutating = isMutating
            self.isAsync = isAsync
            self.thrown = thrown
            self.generics = generics
            self.parameters = parameters
            self.names = names ?? parameters.map { _ in "_" }
            self.defaults = defaults ?? parameters.map { _ in "" }
            self.result = result
            self.isStored = isStored
            self.hasLogic = hasLogic
            self.isWrittenOut = isWrittenOut
            self.isLiteral = isLiteral
            self.digest = digest
            self.words = words
            self.condition = condition
            self.file = file
            self.line = line
            self.lastLine = lastLine ?? line
        }
    }
}

extension Census.Member {
    public typealias Digest = Tagged<Census.Member, Swift.String>
}
