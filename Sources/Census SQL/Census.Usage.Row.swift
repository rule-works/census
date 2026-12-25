#if SQL
    public import Census
    public import SQL
    public import Tagged

    extension Census.Usage {
        public enum Row {}
    }

    extension Census.Usage.Row {
        public static func targets(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Target> {
            Census.Target.Record.of(revision.underlying).select { Target.Columns(package: $0.package, name: $0.name, kind: $0.kind) }
        }

        public static func declarations(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Declaration> {
            Census.Declaration.Written.of(revision.underlying).select {
                Declaration.Columns(
                    package: $0.package,
                    target: $0.target,
                    path: $0.path,
                    kind: $0.kind,
                    access: $0.access,
                    associated: $0.associated,
                    inherits: $0.inherits,
                    file: $0.file,
                    line: $0.line
                )
            }
        }

        public static func members(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Member> {
            Census.Member.Record.of(revision.underlying).select {
                Member.Columns(
                    package: $0.package,
                    target: $0.target,
                    owner: $0.owner,
                    kind: $0.kind,
                    name: $0.name,
                    access: $0.access,
                    isStatic: $0.isStatic,
                    isStored: $0.isStored,
                    passes: $0.passes,
                    file: $0.file,
                    line: $0.line
                )
            }
        }

        public static func extensions(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Extension> {
            Census.Extension.Record.of(revision.underlying).where { $0.conformances.neq("[]") }.distinct().select {
                Extension.Columns(package: $0.package, target: $0.target, extended: $0.extended, conformances: $0.conformances)
            }
        }

        public static func uses(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Name> {
            Census.Member.Use.Record.of(revision.underlying).distinct().select { Name.Columns(package: $0.package, target: $0.target, name: $0.name) }
        }

        public static func calls(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Name> {
            Census.Member.Call.Record.of(revision.underlying).distinct().select { Name.Columns(package: $0.package, target: $0.target, name: $0.name) }
        }

        public static func references(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Reference> {
            Census.Reference.Resolved.Record.of(revision.underlying).distinct().select {
                Reference.Columns(
                    package: $0.package,
                    target: $0.target,
                    from: $0.from,
                    type: $0.type,
                    declaringPackage: $0.declaringPackage,
                    declaringTarget: $0.declaringTarget
                )
            }
        }

        public static func mentions(of revision: Census.Revision.ID) -> some SQL::SQL.Statement<Mention> {
            Census.Reference.Record.of(revision.underlying).distinct().select {
                Mention.Columns(package: $0.package, target: $0.target, from: $0.from, chain: $0.chain)
            }
        }
    }
#endif
