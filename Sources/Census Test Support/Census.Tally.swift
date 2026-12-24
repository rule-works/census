#if Store && Rules
    import Cardinal
    public import Census
    import Census_SQL
    import Tagged

    extension Census.Tally {
        public init(_ reading: Census.Run.Reading) {
            var packages = 0
            var dependencies = 0
            var products = 0
            var targets = 0
            var declarations = 0
            var traits = 0
            var requirements = 0
            var imports = 0
            var failures = 0
            var written = 0
            var members = 0
            var extensions = 0
            var uses = 0
            var calls = 0
            var references = 0
            var resolved = 0
            let referred = reading.resolved.map { Census.Reference.Resolved.Record($0, revision: .init(0)) }.distinct.reduce(into: [:]) { counts, row in
                counts[Census.Package.ID(row.package), default: 0] += 1
            }
            for facts in reading.revisions {
                packages += facts.packages.count
                dependencies += facts.dependencies.count
                products += facts.products.count
                targets += facts.targets.count
                declarations += facts.declarations.filter { $0.access == .public }.count
                traits += facts.traits.count
                requirements += facts.requirements.count
                imports += facts.imports.count
                failures += facts.failures.count
                written += facts.declarations.count
                members += facts.members.count
                extensions += facts.extensions.count
                uses += [Census.Member.Use](counted: facts.uses).count
                calls += facts.calls.map { Census.Member.Call.Record($0, revision: .init(0)) }.distinct.count
                references += facts.references.map { Census.Reference.Record($0, revision: .init(0)) }.distinct.count
                resolved += facts.packages.reduce(0) { $0 + (referred[$1.id] ?? 0) }
            }
            self.init(
                revisions: Cardinal(UInt(reading.revisions.count)),
                packages: Cardinal(UInt(packages)),
                dependencies: Cardinal(UInt(dependencies)),
                products: Cardinal(UInt(products)),
                targets: Cardinal(UInt(targets)),
                declarations: Cardinal(UInt(declarations)),
                traits: Cardinal(UInt(traits)),
                requirements: Cardinal(UInt(requirements)),
                imports: Cardinal(UInt(imports)),
                failures: Cardinal(UInt(failures)),
                written: Cardinal(UInt(written)),
                members: Cardinal(UInt(members)),
                extensions: Cardinal(UInt(extensions)),
                uses: Cardinal(UInt(uses)),
                calls: Cardinal(UInt(calls)),
                references: Cardinal(UInt(references)),
                resolved: Cardinal(UInt(resolved))
            )
        }
    }
#endif
