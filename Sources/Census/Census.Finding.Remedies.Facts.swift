import Package
import Tagged

extension Census.Finding.Remedies {
    public struct Facts: Sendable {
        let holders: Set<Census.Finding.Remedies.Holder>
        var protocols: Set<Census.Declaration.Path> = []
        public private(set) var members: [Census.Member] = []
        public private(set) var declarations: [Census.Declaration] = []
        public private(set) var extensions: [Census.Extension] = []

        public init(copies: [Census.Copy.Place], passages: [Census.Passage.Place]) {
            var holders: Set<Census.Finding.Remedies.Holder> = []
            for place in copies { holders.insert(.init(place.copy)) }
            for place in passages {
                holders.insert(.init(package: place.passage.package, target: place.passage.target, declaration: place.passage.declaration))
            }
            self.holders = holders
        }
    }
}

extension Census.Finding.Remedies.Facts {
    public mutating func keep(declarations read: [Census.Declaration]) {
        let owners = Set(holders.compactMap(Census.Finding.Remedies.Protocols.Owner.init))
        for declaration in read
        where declaration.kind == .protocol || !declaration.inherits.isEmpty
            || owners.contains(.init(package: declaration.package, path: declaration.path))
        {
            if declaration.kind == .protocol { protocols.insert(declaration.path) }
            declarations.append(declaration)
        }
    }

    public mutating func keep(extensions read: [Census.Extension]) {
        extensions += read.filter { !$0.conformances.isEmpty }
    }

    public mutating func keep(members read: [Census.Member]) {
        members += read.filter { member in
            holders.contains(.init(member)) || (!member.isInExtension && protocols.contains(member.owner))
        }
    }
}
