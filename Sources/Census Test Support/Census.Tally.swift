#if Store && Rules
    import Cardinal
    public import Census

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
            let referred = [Census.Reference.Resolved](counted: reading.resolved).reduce(into: [:]) { counts, reference in
                counts[reference.package, default: 0] += 1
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
                calls += [Census.Member.Call](counted: facts.calls).count
                references += [Census.Reference](counted: facts.references).count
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
