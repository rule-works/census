#if Store && Rules
    public import Census
    import GitHub_API
    import Package
    import Package_Manager_Model
    import Path
    import Tagged
    import Text
    public import Time

    extension Census.Run.Reading {
        public static func recalled(at: Time.Instant) -> Self {
            let slug = GitHub.API.Repository.Slug(owner: "invented", name: "recalled")
            let package: Census.Package.ID = .init(slug.description)
            let file: Path::Path = .invented("Sources/Recalled/Recalled.swift")
            var facts = Census.Revision.Facts(
                revision: .init(repository: .init(id: .init(slug.description), origin: slug, organization: "invented"), commit: .invented(77)),
                class: .atom,
                description: "Invented."
            )
            facts.packages = [.init(id: package, name: "recalled", tools: .init(major: 6, minor: 4, patch: 0))]
            facts.dependencies = [
                .init(
                    package: package,
                    identity: "path",
                    location: "https://github.com/invented/path.git",
                    requirement: "main",
                    traits: ["Walk"],
                    conditions: ["linux"]
                )
            ]
            facts.products = [
                .init(package: package, name: "Recalled", targets: ["Recalled"]),
                .init(package: package, name: "recall", kind: .executable, targets: ["Recalled"]),
            ]
            facts.targets = [
                .init(package: package, name: "Recalled", path: .invented("Sources/Recalled"), files: 1, lines: 40, gates: ["Walk"], reads: ["Walk"])
            ]
            facts.traits = [.init(package: package, name: "Walk", enables: [])]
            facts.requirements = [
                .init(package: package, target: "Recalled", name: "Path", provider: "path", platforms: ["linux"], traits: ["Walk"])
            ]
            facts.imports = [.init(package: package, target: "Recalled", module: "Path", access: .public, isExported: true, attributes: ["_exported"], files: 1)]
            facts.locks = [.init(package: package, target: "Recalled", owner: ["Recalled"], name: "held", type: "Mutex<Int>", reason: "a reason", file: file, line: 3)]
            facts.mentions = [.init(package: package, target: "Recalled", file: file, name: "Int", lines: [5, 9])]
            facts.failures = [.init(package: package, reason: "an invented failure")]
            facts.declarations = [
                .init(package: package, target: "Recalled", path: ["Recalled"], stored: 1, inherits: ["Sendable"], file: file, line: 1, lastLine: 20),
                .init(
                    package: package,
                    target: "Recalled",
                    path: ["Recalled", "a.b Choice"],
                    kind: .enum,
                    access: .private,
                    generics: ["Value"],
                    cases: 2,
                    isInExtension: true,
                    isFrozen: true,
                    staysUnfrozen: true,
                    requirements: "Value: Sendable",
                    module: "Swift",
                    condition: "os(Linux)",
                    file: file,
                    line: 22,
                    lastLine: 30
                ),
                .init(package: package, target: "Recalled", path: ["Name"], kind: .typealias, access: .fileprivate, aliased: "String", file: file, line: 31),
            ]
            facts.members = [
                .init(
                    package: package,
                    target: "Recalled",
                    owner: ["Recalled"],
                    name: "take(_:)",
                    access: .internal,
                    isStatic: true,
                    isMutating: true,
                    isAsync: true,
                    thrown: "Failure",
                    generics: ["Value"],
                    parameters: ["Value"],
                    names: ["value"],
                    defaults: ["nil"],
                    result: "Int",
                    hasLogic: true,
                    digest: "0a",
                    file: file,
                    line: 5,
                    lastLine: 9
                ),
                .init(package: package, target: "Recalled", owner: ["Recalled"], kind: .var, name: "held", access: .private, isStored: true, file: file, line: 3),
            ]
            facts.extensions = [
                .init(
                    package: package,
                    target: "Recalled",
                    extended: ["Recalled"],
                    module: "Recalled",
                    conformances: ["Hashable"],
                    requirements: "Value == Int",
                    surface: 1,
                    nested: 1,
                    file: file,
                    line: 21,
                    lastLine: 40
                )
            ]
            let use = Census.Member.Use(package: package, target: "Recalled", name: "take(_:)")
            let call = Census.Member.Call(package: package, target: "Recalled", from: ["Recalled"], member: "run()", name: "take(_:)", file: file)
            let reference = Census.Reference(
                package: package,
                target: "Recalled",
                from: ["Recalled"],
                member: "take(_:)",
                written: .init(module: "Swift", chain: ["Int"]),
                position: .return,
                isGeneric: false
            )
            facts.uses = [use, use]
            facts.calls = [call, call]
            facts.references = [reference, reference]
            let resolved = Census.Reference.Resolved(
                package: package,
                target: "Recalled",
                from: ["Recalled"],
                member: "take(_:)",
                position: .parameter,
                type: ["Recalled", "a.b Choice"],
                declaring: .init(package: package, target: "Recalled"),
                isAmbiguous: true
            )
            return .init(name: "recalled", at: at, revisions: [facts], resolved: [resolved, resolved])
        }
    }
#endif
