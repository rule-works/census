extension Census.Rule {
    // UNFROZEN: An action for each rule; gains a case for each new rule.
    public enum Action: String, CaseIterable, Hashable, Sendable {
        case uncycle = "break the cycle: no package may depend on itself, through any target, under any trait"
        case nest = "nest the type under a path the package owns, or use the owner's"
        case fold = "fold the package into its parent"
        case absorb = "fold the glue into one of the packages it joins, behind a trait named for the other"
        case evaluate = "make the manifest evaluate"
        case lighten = "take only atoms and standards: move what is taken into one of them, or move it below the standard"
        case empty = "remove the dependency: standard-library-extensions takes no package"
        case name = "name the trait where the manifest declares the dependency"
        case unname = "remove the trait from the dependency's declaration"
        case gate = "take the dependency under `condition: .when(traits: [...])` with a trait named for what its target adds, so a user that does not take that target resolves less"
        case condition =
            "take the dependency under `condition: .when(traits: [...])` with the trait whose code alone uses it, in every source and test target that takes it, so a user that leaves the trait off does not resolve it"
        case publish = "make the dependency public, or move what the package takes from it into a public package"
        case fork = "depend on the fork instead of the outside upstream"
        case boundary = "respect the layer boundary: depend only on upstream libraries or another product's core and Remote"
        case deduplicate = "reuse the upstream declaration, or move the shared type into a library"
        case match = "bring the fork to the upstream's newest version, and state the version it then matches"
        case base = "state with census_state, under baseline, the untouched upstream commit of the version the fork matches, with that version"
        case restore = "restore the layout it was frozen with, or remove @frozen and freeze it again once census has read it unfrozen"
        case untag = "delete the tag from the fork: a version of a fork is a tag on the fork's own history"
        case lower = "take only platform packages of a lower layer: move what is taken into that layer, or move the package up"
        case move =
            "move the type into the package that owns its namespace: no other dependency of this package reaches that one, so it can hold the type without a cycle"
        case descend =
            "move the body into a library: it names no type of its repository, so the package it names highest, or a new library above it, can hold it"
        case connect =
            "repair the target: split the part off, or connect it where the link is what was missing, or improve the rule where the finding is false"
        case share =
            "keep one body: move it into a package that each repository takes, or improve the rule where the finding is false"
        case once =
            "write it once: name what the statements do and call it from each place, or improve the rule where the finding is false"
        case lend =
            "keep the statements in one place: move them into a package that each repository takes, or improve the rule where the finding is false"
        case take =
            "call what the lower package has, made public where it is not, or improve the rule where the finding is false"
        case point =
            "take the algorithm the number belongs to from the one package that holds it, or improve the rule where the finding is false"
        case separate =
            "move the glue into a target of the package that owns the other type, behind a trait, or down into a third package: a package that takes a peer must not be tested by a dependency of that peer"
        case succeed =
            "implement the later document, or state with census_state, under later, that the package follows it or on purpose does not, each with its reason: the README then says it"
        case update =
            "take in what each later document changes, or state with census_state, under later, that the package follows it or on purpose does not, each with its reason: the README then says it"
        case forward = "call the lower declaration from its one user and delete this one"
        case drop = "take the lower package and remove this dependency"
        case prune = "delete the declaration, or improve the rule where the finding is false"
    }
}

extension Census.Rule.Action {
    public init(_ rule: Census.Rule) {
        switch rule {
        case .packageCycle: self = .uncycle
        case .duplicatePath: self = .nest
        case .kindPackage: self = .fold
        case .gluePackage: self = .absorb
        case .unreadManifest: self = .evaluate
        case .standardDependency: self = .lighten
        case .extensionsDependency: self = .empty
        case .unnamedTrait: self = .name
        case .unneededTrait: self = .unname
        case .untraitedPartialDependency: self = .gate
        case .unconditionedTraitDependency: self = .condition
        case .privateDependency: self = .publish
        case .upstreamFork: self = .fork
        case .productBoundary: self = .boundary
        case .duplicateDownstream: self = .deduplicate
        case .staleFork: self = .match
        case .missingBaseline: self = .base
        case .frozenLayoutChange: self = .restore
        case .upstreamTag: self = .untag
        case .platformLayer: self = .lower
        case .lowerNamespace: self = .move
        case .generalBody: self = .descend
        case .unlinkedParts: self = .connect
        case .bodyCopy: self = .share
        case .peerGlue: self = .separate
        case .repeatedPassage: self = .once
        case .sharedPassage: self = .lend
        case .lowerPassage: self = .take
        case .sharedNumber: self = .point
        case .replacedDocument: self = .succeed
        case .changedDocument: self = .update
        case .forwarded: self = .forward
        case .relayed: self = .drop
        case .unreached: self = .prune
        }
    }
}

extension Census.Rule.Action: CustomStringConvertible {
    public var description: String { rawValue }
}
