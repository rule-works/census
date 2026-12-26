#if Reader
    internal import Cardinal
    internal import Census
    internal import SwiftSyntax
    internal import Text

    extension Census.Reader.Walker {
        final class Visitor: SyntaxVisitor {
            var facts = Census.Reader.Facts()
            var uses: [Swift.String: Swift.Int] = [:]
            var quoted: Swift.Set<Swift.String> = []
            var bare: Swift.Set<Swift.String> = []
            let location: Census.Reader.Walker.Location
            private var bound = Census.Reader.Walker.Bound()
            var scopes: [Scope] = []
            var pushed: [Swift.Bool] = []
            let converter: SourceLocationConverter

            init(tree: SourceFileSyntax, at location: Census.Reader.Walker.Location) {
                self.location = location
                converter = SourceLocationConverter(fileName: "", tree: tree)
                super.init(viewMode: .sourceAccurate)
            }

            var from: [Swift.String] {
                scopes.last { $0.kind != .generics }?.path.components ?? []
            }

            var moduleSelector: Swift.String {
                scopes.last { $0.kind != .generics }?.moduleSelector ?? ""
            }

            var implies: Swift.Bool {
                scopes.contains { $0.kind == .extension }
            }

            var requirements: Swift.String {
                scopes.last { $0.kind == .extension }?.requirements ?? ""
            }

            func line(_ node: some SyntaxProtocol) -> Text.Line.Number {
                .init(Swift.UInt(node.startLocation(converter: converter).line))
            }

            func lastLine(_ node: some SyntaxProtocol) -> Text.Line.Number {
                .init(Swift.UInt(node.endLocation(converter: converter, afterTrailingTrivia: false).line))
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                declare(
                    node,
                    name: node.name,
                    kind: .`struct`,
                    modifiers: node.modifiers,
                    generics: node.genericParameterClause,
                    inheritance: node.inheritanceClause,
                    members: node.memberBlock
                )
                return .visitChildren
            }
            override func visitPost(_ node: StructDeclSyntax) { pop() }

            override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
                declare(
                    node,
                    name: node.name,
                    kind: .`enum`,
                    modifiers: node.modifiers,
                    generics: node.genericParameterClause,
                    inheritance: node.inheritanceClause,
                    members: node.memberBlock
                )
                return .visitChildren
            }
            override func visitPost(_ node: EnumDeclSyntax) { pop() }

            override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
                declare(
                    node,
                    name: node.name,
                    kind: .`class`,
                    modifiers: node.modifiers,
                    generics: node.genericParameterClause,
                    inheritance: node.inheritanceClause,
                    members: node.memberBlock
                )
                return .visitChildren
            }
            override func visitPost(_ node: ClassDeclSyntax) { pop() }

            override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
                declare(
                    node,
                    name: node.name,
                    kind: .actor,
                    modifiers: node.modifiers,
                    generics: node.genericParameterClause,
                    inheritance: node.inheritanceClause,
                    members: node.memberBlock
                )
                return .visitChildren
            }
            override func visitPost(_ node: ActorDeclSyntax) { pop() }

            override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
                let associated = Self.members(node.memberBlock).compactMap {
                    $0.as(AssociatedTypeDeclSyntax.self).map { Self.strip($0.name.text) }
                }
                declare(
                    node,
                    name: node.name,
                    kind: .`protocol`,
                    modifiers: node.modifiers,
                    generics: nil,
                    inheritance: node.inheritanceClause,
                    members: node.memberBlock,
                    extraGenerics: associated
                )
                return .visitChildren
            }
            override func visitPost(_ node: ProtocolDeclSyntax) { pop() }

            override func visit(_ node: TypeAliasDeclSyntax) -> SyntaxVisitorContinueKind {
                if Self.inBody(Syntax(node)) {
                    pushGenerics(node.genericParameterClause)
                    return .visitChildren
                }
                facts.declarations.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        path: .init(from + [Self.strip(node.name.text)]),
                        kind: .typealias,
                        access: effectiveAccess(node.modifiers),
                        generics: Self.names(node.genericParameterClause),
                        aliased: node.initializer.value.trimmedDescription,
                        isInExtension: scopes.last?.kind == .extension,
                        requirements: requirements,
                        module: moduleSelector,
                        condition: Self.condition(Syntax(node)),
                        file: location.file,
                        line: line(node),
                        lastLine: lastLine(node)
                    )
                )
                pushGenerics(node.genericParameterClause)
                return .visitChildren
            }
            override func visitPost(_ node: TypeAliasDeclSyntax) { pop() }

            override func visit(_ node: MacroDeclSyntax) -> SyntaxVisitorContinueKind {
                if !Self.inBody(Syntax(node)) {
                    facts.declarations.append(
                        .init(
                            package: location.package,
                            target: location.target,
                            path: .init(from + [Self.strip(node.name.text)]),
                            kind: .macro,
                            access: effectiveAccess(node.modifiers),
                            generics: Self.names(node.genericParameterClause),
                            aliased: node.definition?.value.trimmedDescription ?? "",
                            isInExtension: scopes.last?.kind == .extension,
                            requirements: requirements,
                            module: moduleSelector,
                            condition: Self.condition(Syntax(node)),
                            file: location.file,
                            line: line(node),
                            lastLine: lastLine(node)
                        )
                    )
                }
                pushGenerics(node.genericParameterClause)
                return .visitChildren
            }
            override func visitPost(_ node: MacroDeclSyntax) { pop() }

            override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
                let (module, chain) = Self.chain(node.extendedType) ?? ("", [node.extendedType.trimmedDescription])
                let written = Self.access(node.modifiers)
                let members = Self.members(node.memberBlock)
                let publicMembers = members.filter { member in
                    let own = Self.access(Self.modifiers(member))
                    return own == .public || (own == nil && written == .public)
                }.count
                facts.extensions.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        extended: .init(chain),
                        module: module,
                        conformances: Self.inherited(node.inheritanceClause),
                        requirements: node.genericWhereClause?.requirements.trimmedDescription ?? "",
                        surface: Cardinal(Swift.UInt(publicMembers)),
                        nested: Cardinal(Swift.UInt(members.filter(Self.isTypeDeclaration).count)),
                        condition: Self.condition(Syntax(node)),
                        file: location.file,
                        line: line(node),
                        lastLine: lastLine(node)
                    )
                )
                scopes.append(
                    .init(
                        kind: .extension,
                        path: .init(chain),
                        generics: [],
                        moduleSelector: module,
                        access: written == .private ? .fileprivate : written,
                        requirements: Census.Reader.Walker.Signature.spaced(
                            node.genericWhereClause?.requirements.trimmedDescription ?? ""
                        )
                    )
                )
                pushed.append(true)
                return .visitChildren
            }
            override func visitPost(_ node: ExtensionDeclSyntax) { pop() }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                let signature = Census.Reader.Walker.Signature(node)
                member(signature, at: node.name, in: node, through: node, modifiers: node.modifiers)
                passages(of: signature, in: node.body?.statements, at: node)
                pushGenerics(node.genericParameterClause)
                return .visitChildren
            }
            override func visitPost(_ node: FunctionDeclSyntax) { pop() }

            override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
                let signature = Census.Reader.Walker.Signature(node)
                member(signature, at: node.initKeyword, in: node, through: node, modifiers: node.modifiers)
                passages(of: signature, in: node.body?.statements, at: node)
                pushGenerics(node.genericParameterClause)
                return .visitChildren
            }
            override func visitPost(_ node: InitializerDeclSyntax) { pop() }

            override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
                let signature = Census.Reader.Walker.Signature(node)
                member(signature, at: node.subscriptKeyword, in: node, through: node, modifiers: node.modifiers)
                passages(of: signature, in: Census.Reader.Walker.Logic.getter(node.accessorBlock), at: node)
                pushGenerics(node.genericParameterClause)
                return .visitChildren
            }
            override func visitPost(_ node: SubscriptDeclSyntax) { pop() }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                for binding in node.bindings {
                    let signature = Census.Reader.Walker.Signature(binding, in: node)
                    member(signature, at: binding, in: node, through: binding, modifiers: node.modifiers)
                    passages(of: signature, in: Census.Reader.Walker.Signature.body(binding), at: binding)
                    if signature.stored, !Self.local(Syntax(binding)), let lock = Census.Reader.Walker.Lock(binding, in: node) {
                        facts.locks.append(
                            .init(
                                package: location.package,
                                target: location.target,
                                owner: .init(from),
                                name: signature.name,
                                type: lock.type,
                                reason: lock.reason,
                                file: location.file,
                                line: line(binding)
                            )
                        )
                    }
                }
                return .visitChildren
            }

            override func visit(_ node: EnumCaseDeclSyntax) -> SyntaxVisitorContinueKind {
                for element in node.elements {
                    member(.init(element), at: element, in: node, through: element, modifiers: node.modifiers)
                }
                return .visitChildren
            }

            override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
                if !Self.called(Syntax(node)) {
                    use(Self.spelled(node.declName))
                    call(Self.spelled(node.declName), at: Syntax(node))
                }
                return .visitChildren
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                var callee = node.calledExpression
                if let specialised = callee.as(GenericSpecializationExprSyntax.self) { callee = specialised.expression }
                let named = callee.as(MemberAccessExprSyntax.self)?.declName ?? callee.as(DeclReferenceExprSyntax.self)
                let labels = node.arguments.map { $0.label?.text ?? "_" }
                if callee.is(ArrayExprSyntax.self) || callee.is(DictionaryExprSyntax.self) || named.map({ Self.titled(Self.strip($0.baseName.text)) }) == true {
                    call("init" + Census.Reader.Walker.Signature.labels(labels), at: Syntax(node), type: Self.constructed(callee))
                }
                guard let named else { return .visitChildren }
                let spelled: Swift.String
                if named.argumentNames != nil {
                    spelled = Self.spelled(named)
                } else {
                    spelled = Self.strip(named.baseName.text) + Census.Reader.Walker.Signature.labels(labels)
                }
                use(Self.projected(spelled))
                let closed = Self.strip(named.baseName.text) + Census.Reader.Walker.Signature.labels(labels + Self.trailing(node))
                call(Self.projected(named.argumentNames == nil ? closed : spelled), at: Syntax(node), type: Self.constructed(callee))
                return .visitChildren
            }

            static func trailing(_ node: FunctionCallExprSyntax) -> [Swift.String] {
                guard node.trailingClosure != nil else { return [] }
                return ["_"] + node.additionalTrailingClosures.map(\.label.text)
            }

            override func visit(_ node: KeyPathPropertyComponentSyntax) -> SyntaxVisitorContinueKind {
                use(Self.strip(node.declName.baseName.text))
                return .visitChildren
            }

            override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
                var components = node.path.map { Self.strip($0.name.text) }
                if node.importKindSpecifier != nil, components.count > 1 { components.removeLast() }
                let attributes = node.attributes.compactMap { element -> Swift.String? in
                    element.as(AttributeSyntax.self)?.attributeName.trimmedDescription
                }
                facts.imports.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        module: components.joined(separator: "."),
                        access: Self.access(node.modifiers),
                        isExported: attributes.contains("_exported"),
                        attributes: attributes,
                        condition: Self.condition(Syntax(node))
                    )
                )
                return .skipChildren
            }

            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                if let member = node.parent?.as(MemberTypeSyntax.self), member.baseType.id == node.id {
                    return .visitChildren
                }
                reference(TypeSyntax(node))
                return .visitChildren
            }

            override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
                if let member = node.parent?.as(MemberTypeSyntax.self), member.baseType.id == node.id {
                    return .visitChildren
                }
                reference(TypeSyntax(node))
                return .visitChildren
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                if let member = node.parent?.as(MemberAccessExprSyntax.self), member.declName.id == node.id {
                    return .visitChildren
                }
                let name = Self.strip(node.baseName.text)
                if !Self.called(Syntax(node)) {
                    if implies, name != "self", name != "super" { use(Self.projected(name)) }
                    call(Self.projected(name), at: Syntax(node))
                    bare.insert(Self.projected(name))
                    value(name, at: node)
                }
                guard Self.titled(name) else { return .visitChildren }
                var chain = [name]
                var current = Syntax(node)
                while let parent = current.parent {
                    if let specialised = parent.as(GenericSpecializationExprSyntax.self),
                        specialised.expression.id == current.id
                    {
                        current = parent
                        continue
                    }
                    if let member = parent.as(MemberAccessExprSyntax.self), member.base?.id == current.id {
                        let next = Self.strip(member.declName.baseName.text)
                        guard Self.titled(next) else { break }
                        chain.append(next)
                        current = parent
                        continue
                    }
                    break
                }
                let position: Census.Reference.Position = Self.inBody(Syntax(node)) ? .body : .other
                record(
                    module: node.moduleSelector.map { Self.strip($0.moduleName.text) } ?? "",
                    chain: chain,
                    position: position,
                    member: Self.member(heading: Syntax(node), at: position)
                )
                return .visitChildren
            }

            func reference(_ type: TypeSyntax) {
                guard let (module, chain) = Self.chain(type) else { return }
                let position = Self.position(Syntax(type))
                record(module: module, chain: chain, position: position, member: Self.member(heading: Syntax(type), at: position))
            }

            func record(
                module: Swift.String,
                chain: [Swift.String],
                position: Census.Reference.Position,
                member: Swift.String = ""
            ) {
                guard let first = chain.first else { return }
                if first == "Self" && chain.count == 1 && member.isEmpty { return }
                if first == "_" || first == "Any" && chain.count == 1 { return }
                let generic = module.isEmpty && scopes.contains { $0.generics.contains(first) }
                facts.references.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        from: .init(position == .extension ? [] : from),
                        member: member,
                        written: .init(module: module, chain: .init(chain)),
                        position: position,
                        isGeneric: generic
                    )
                )
            }

            func declare(
                _ node: some DeclSyntaxProtocol,
                name: TokenSyntax,
                kind: Census.Declaration.Kind,
                modifiers: DeclModifierListSyntax,
                generics: GenericParameterClauseSyntax?,
                inheritance: InheritanceClauseSyntax?,
                members: MemberBlockSyntax,
                extraGenerics: [Swift.String] = []
            ) {
                if Self.inBody(Syntax(node)) {
                    pushed.append(false)
                    return
                }
                let path = from + [Self.strip(name.text)]
                let flattened = Self.members(members)
                let cases: Cardinal? =
                    kind == .enum
                    ? Cardinal(Swift.UInt(flattened.reduce(0) { $0 + ($1.as(EnumCaseDeclSyntax.self)?.elements.count ?? 0) }))
                    : nil
                let stored = flattened.reduce(0) { total, member in
                    guard let variable = member.as(VariableDeclSyntax.self) else { return total }
                    return total + Self.storedBindings(variable)
                }
                let enclosing = scopes.last
                let effective = effectiveAccess(modifiers)
                let parameters = Self.names(generics)
                facts.declarations.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        path: .init(path),
                        kind: kind,
                        access: effective,
                        generics: parameters,
                        associated: extraGenerics,
                        cases: cases,
                        stored: Cardinal(Swift.UInt(stored)),
                        inherits: Self.inherited(inheritance),
                        isInExtension: enclosing?.kind == .extension,
                        isFrozen: Self.isFrozen(Syntax(node)),
                        staysUnfrozen: Self.staysUnfrozen(Syntax(node)),
                        requirements: requirements,
                        module: moduleSelector,
                        condition: Self.condition(Syntax(node)),
                        file: location.file,
                        line: line(node),
                        lastLine: lastLine(node)
                    )
                )
                scopes.append(
                    .init(
                        kind: .type,
                        path: .init(path),
                        generics: parameters + extraGenerics,
                        moduleSelector: moduleSelector,
                        access: effective
                    )
                )
                pushed.append(true)
            }

            func member(
                _ signature: Census.Reader.Walker.Signature,
                at node: some SyntaxProtocol,
                in declaration: some SyntaxProtocol,
                through last: some SyntaxProtocol,
                modifiers: DeclModifierListSyntax
            ) {
                if Self.local(Syntax(node)) { return }
                let enclosing = scopes.last
                var access = effectiveAccess(modifiers)
                if let enclosing, enclosing.kind == .type, signature.kind == .case || Self.requirement(Syntax(node)) {
                    access = enclosing.access ?? access
                }
                let written = modifiers.map(\.name.text)
                facts.members.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        owner: .init(from),
                        isInExtension: enclosing?.kind == .extension,
                        kind: signature.kind,
                        name: signature.name,
                        access: access,
                        isStatic: written.contains("static") || written.contains("class"),
                        isMutating: signature.mutating || written.contains("mutating"),
                        isAsync: signature.async,
                        thrown: signature.thrown,
                        generics: signature.generics,
                        parameters: signature.parameters,
                        names: signature.names,
                        defaults: signature.defaults,
                        result: signature.result,
                        isStored: signature.stored,
                        hasLogic: signature.logic,
                        isWrittenOut: signature.writtenOut,
                        isLiteral: signature.literal,
                        digest: .init(signature.digest.shape),
                        words: signature.digest.words,
                        condition: Self.condition(Syntax(node)),
                        file: location.file,
                        line: line(declaration),
                        lastLine: lastLine(last),
                        passes: signature.passes,
                        isSynthesizable: declaration.as(FunctionDeclSyntax.self).flatMap {
                            Census.Reader.Walker.Synthesized.isWritten($0, in: from)
                        }
                    )
                )
            }

            func passages(of signature: Census.Reader.Walker.Signature, in body: CodeBlockItemListSyntax?, at node: some SyntaxProtocol) {
                if Self.local(Syntax(node)) { return }
                let declaration = (from + [signature.name]).joined(separator: ".")
                func add(_ kind: Census.Passage.Kind, _ digests: [Swift.String]) {
                    facts.passages += digests.map {
                        .init(package: location.package, target: location.target, declaration: declaration, kind: kind, digest: .init($0))
                    }
                }
                if signature.logic { add(.statements, Census.Reader.Walker.Passages.statements(body)) }
                add(.number, Census.Reader.Walker.Passages.numbers(node))
            }

            func call(_ name: Swift.String, at node: Syntax, type: Swift.String = "") {
                guard !name.isEmpty else { return }
                facts.calls.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        from: .init(from),
                        member: Self.member(heading: node, at: .body),
                        name: name,
                        type: type,
                        file: location.file
                    )
                )
            }

            func value(_ written: Swift.String, at node: DeclReferenceExprSyntax) {
                let name = Self.projected(written)
                guard !Self.capitalised(name), !["self", "super", "_"].contains(name) else { return }
                guard node.parent?.is(KeyPathPropertyComponentSyntax.self) != true, !bound.binds(name, around: Syntax(node)) else { return }
                facts.values.append(
                    .init(
                        package: location.package,
                        target: location.target,
                        from: .init(from),
                        member: Self.member(heading: Syntax(node), at: .body),
                        name: name,
                        file: location.file
                    )
                )
            }

            override func visit(_ node: StringSegmentSyntax) -> SyntaxVisitorContinueKind {
                facts.qualified += Census.Reader.Qualified.written(in: node.content.text, from: from)
                let words = node.content.text.split { !($0.isLetter || $0.isNumber || $0 == "_") }
                for word in words where word.first?.isLowercase == true { quoted.insert(Swift.String(word)) }
                return .visitChildren
            }

            func use(_ name: Swift.String) {
                guard !name.isEmpty, !Self.capitalised(name) else { return }
                uses[name, default: 0] += 1
            }

            func pushGenerics(_ clause: GenericParameterClauseSyntax?) {
                let names = Self.names(clause)
                guard !names.isEmpty else {
                    pushed.append(false)
                    return
                }
                scopes.append(.init(kind: .generics, path: [], generics: names, moduleSelector: "", access: nil))
                pushed.append(true)
            }

            func pop() {
                if pushed.popLast() == true { scopes.removeLast() }
            }

            func effectiveAccess(_ modifiers: DeclModifierListSyntax) -> Census.Access {
                if let written = Self.access(modifiers) { return written }
                if let enclosing = scopes.last, enclosing.kind == .extension, let inherited = enclosing.access {
                    return inherited
                }
                return .internal
            }
        }
    }

    extension Census.Reader.Walker.Visitor {
        static func strip(_ text: Swift.String) -> Swift.String {
            guard text.hasPrefix("`"), text.hasSuffix("`"), text.count >= 2 else { return text }
            return Swift.String(text.dropFirst().dropLast())
        }

        static func constructed(_ callee: ExprSyntax) -> Swift.String {
            var names: [Swift.String] = []
            var next: ExprSyntax? = callee
            if let member = callee.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "init" { next = member.base }
            while let current = next {
                if let specialised = current.as(GenericSpecializationExprSyntax.self) {
                    next = specialised.expression
                } else if let reference = current.as(DeclReferenceExprSyntax.self) {
                    names.append(strip(reference.baseName.text))
                    next = nil
                } else if let member = current.as(MemberAccessExprSyntax.self), member.base != nil {
                    names.append(strip(member.declName.baseName.text))
                    next = member.base
                } else {
                    return ""
                }
            }
            guard !names.isEmpty, names.allSatisfy(titled) else { return "" }
            return names.reversed().joined(separator: ".")
        }

        static func capitalised(_ name: Swift.String) -> Swift.Bool {
            name.first?.isUppercase ?? false
        }

        static func titled(_ name: Swift.String) -> Swift.Bool {
            capitalised(name) || name.first?.isNumber == true
        }

        static func chain(_ type: TypeSyntax) -> (Swift.String, [Swift.String])? {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return (identifier.moduleSelector.map { strip($0.moduleName.text) } ?? "", [strip(identifier.name.text)])
            }
            if let member = type.as(MemberTypeSyntax.self) {
                guard let (module, base) = chain(member.baseType) else { return nil }
                return (module, base + [strip(member.name.text)])
            }
            if let attributed = type.as(AttributedTypeSyntax.self) {
                return chain(attributed.baseType)
            }
            return nil
        }

        static func access(_ modifiers: DeclModifierListSyntax) -> Census.Access? {
            for modifier in modifiers where modifier.detail == nil {
                if modifier.name.text == "open" { return .public }
                if let written = Census.Access(rawValue: modifier.name.text) { return written }
            }
            return nil
        }

        static func modifiers(_ declaration: DeclSyntax) -> DeclModifierListSyntax {
            declaration.asProtocol((any WithModifiersSyntax).self)?.modifiers ?? []
        }

        static func names(_ clause: GenericParameterClauseSyntax?) -> [Swift.String] {
            clause?.parameters.map { strip($0.name.text) } ?? []
        }

        static func inherited(_ clause: InheritanceClauseSyntax?) -> [Swift.String] {
            clause?.inheritedTypes.map { $0.type.trimmedDescription } ?? []
        }

        static func isTypeDeclaration(_ declaration: DeclSyntax) -> Swift.Bool {
            declaration.asProtocol((any DeclGroupSyntax).self) != nil && declaration.asProtocol((any NamedDeclSyntax).self) != nil
                || declaration.is(TypeAliasDeclSyntax.self)
        }

        static func members(_ block: MemberBlockSyntax) -> [DeclSyntax] {
            var result: [DeclSyntax] = []
            func collect(_ list: MemberBlockItemListSyntax) {
                for item in list {
                    if let conditional = item.decl.as(IfConfigDeclSyntax.self) {
                        for clause in conditional.clauses {
                            if case .decls(let nested) = clause.elements { collect(nested) }
                        }
                    } else {
                        result.append(item.decl)
                    }
                }
            }
            collect(block.members)
            return result
        }

        static func isFrozen(_ node: Syntax) -> Swift.Bool {
            guard let attributes = node.asProtocol((any WithAttributesSyntax).self)?.attributes else { return false }
            return attributes.contains { element in
                guard let attribute = element.as(AttributeSyntax.self) else { return false }
                let name = attribute.attributeName.trimmedDescription
                return name == "frozen" || name == "_fixed_layout"
            }
        }

        static func staysUnfrozen(_ node: Syntax) -> Swift.Bool {
            node.leadingTrivia.contains { piece in
                guard case .lineComment(let text) = piece else { return false }
                return text.dropFirst(2).drop { $0 == " " }.hasPrefix("UNFROZEN:")
            }
        }

        static func storedBindings(_ variable: VariableDeclSyntax) -> Swift.Int {
            if variable.modifiers.contains(where: { ["static", "class"].contains($0.name.text) }) { return 0 }
            return variable.bindings.filter { binding in
                guard let block = binding.accessorBlock else { return true }
                switch block.accessors {
                case .getter: return false

                case .accessors(let accessors):
                    return accessors.allSatisfy { ["willSet", "didSet"].contains($0.accessorSpecifier.text) }
                }
            }.count
        }

        static func inBody(_ node: Syntax) -> Swift.Bool {
            var current = node
            while let parent = current.parent {
                if parent.is(CodeBlockSyntax.self) || parent.is(ClosureExprSyntax.self) { return true }
                if let block = parent.as(AccessorBlockSyntax.self), case .getter = block.accessors { return true }
                if parent.is(MemberBlockSyntax.self) || parent.is(SourceFileSyntax.self) { return false }
                current = parent
            }
            return false
        }

        static func thrown(_ node: Syntax) -> Swift.Bool {
            var current = node
            while let parent = current.parent {
                if parent.is(ThrowsClauseSyntax.self) { return true }
                if parent.is(CodeBlockItemSyntax.self) || parent.is(MemberBlockSyntax.self) || parent.is(SourceFileSyntax.self) {
                    return false
                }
                current = parent
            }
            return false
        }

        static func local(_ node: Syntax) -> Swift.Bool {
            var current = node
            while let parent = current.parent {
                if parent.is(CodeBlockSyntax.self) || parent.is(ClosureExprSyntax.self) { return true }
                if let block = parent.as(AccessorBlockSyntax.self), case .getter = block.accessors { return true }
                current = parent
            }
            return false
        }

        static func requirement(_ node: Syntax) -> Swift.Bool {
            var current = node
            while let parent = current.parent {
                if parent.is(MemberBlockSyntax.self) { return parent.parent?.is(ProtocolDeclSyntax.self) == true }
                current = parent
            }
            return false
        }

        static func called(_ node: Syntax) -> Swift.Bool {
            var current = node
            if let parent = current.parent?.as(GenericSpecializationExprSyntax.self), parent.expression.id == current.id {
                current = Syntax(parent)
            }
            return current.parent?.as(FunctionCallExprSyntax.self)?.calledExpression.id == current.id
        }

        static func projected(_ name: Swift.String) -> Swift.String {
            name.hasPrefix("$") && name.count > 1 ? Swift.String(name.dropFirst()) : name
        }

        static func spelled(_ reference: DeclReferenceExprSyntax) -> Swift.String {
            let name = strip(reference.baseName.text)
            guard let labels = reference.argumentNames else { return name }
            return name + Census.Reader.Walker.Signature.labels(labels.arguments.map(\.name.text))
        }

        static func member(heading node: Syntax, at position: Census.Reference.Position) -> Swift.String {
            switch position {
            case .parameter, .return, .thrown, .stored, .case, .genericArgument, .constraint, .other, .body: break
            case .inheritance, .extension, .alias: return ""
            }
            var named = ""
            var current = node
            while let parent = current.parent {
                if let function = parent.as(FunctionDeclSyntax.self) {
                    named = Census.Reader.Walker.Signature.name(function)
                } else if let initializer = parent.as(InitializerDeclSyntax.self) {
                    named = Census.Reader.Walker.Signature.name(initializer)
                } else if let declared = parent.as(SubscriptDeclSyntax.self) {
                    named = Census.Reader.Walker.Signature.name(declared)
                } else if let binding = parent.as(PatternBindingSyntax.self), binding.parent?.parent?.is(VariableDeclSyntax.self) == true {
                    named = Census.Reader.Walker.Signature.name(binding)
                } else if let element = parent.as(EnumCaseElementSyntax.self) {
                    named = Census.Reader.Walker.Signature.name(element)
                }
                if parent.is(MemberBlockSyntax.self) || parent.is(SourceFileSyntax.self) { return named }
                current = parent
            }
            return named
        }

        static func position(_ node: Syntax) -> Census.Reference.Position {
            if thrown(node) { return .thrown }
            if inBody(node) { return .body }
            var current = node
            while let parent = current.parent {
                if parent.is(GenericArgumentSyntax.self) { return .genericArgument }
                if parent.is(InheritanceClauseSyntax.self) { return .inheritance }
                if parent.is(GenericWhereClauseSyntax.self) || parent.is(GenericParameterSyntax.self) {
                    return .constraint
                }
                if let declaration = parent.as(ExtensionDeclSyntax.self), declaration.extendedType.id == current.id {
                    return current.id == node.id ? .extension : .genericArgument
                }
                if parent.is(TypeInitializerClauseSyntax.self) {
                    return parent.parent?.is(TypeAliasDeclSyntax.self) == true ? .alias : .other
                }
                if parent.is(EnumCaseParameterSyntax.self) { return .case }
                if parent.is(FunctionParameterSyntax.self) || parent.is(ClosureParameterSyntax.self) {
                    return .parameter
                }
                if parent.is(ReturnClauseSyntax.self), parent.parent?.is(FunctionTypeSyntax.self) != true {
                    return .return
                }
                if parent.is(TypeAnnotationSyntax.self), let binding = parent.parent?.as(PatternBindingSyntax.self) {
                    guard let block = binding.accessorBlock else { return .stored }
                    switch block.accessors {
                    case .getter: return .return

                    case .accessors(let accessors):
                        let observers = accessors.allSatisfy { ["willSet", "didSet"].contains($0.accessorSpecifier.text) }
                        return observers ? .stored : .return
                    }
                }
                if parent.isProtocol((any DeclSyntaxProtocol).self) || parent.is(MemberBlockSyntax.self) {
                    return .other
                }
                current = parent
            }
            return .other
        }

        static func condition(_ node: Syntax) -> Swift.String {
            var parts: [Swift.String] = []
            var current = node
            while let parent = current.parent {
                if let clause = parent.as(IfConfigClauseSyntax.self),
                    let declaration = clause.parent?.parent?.as(IfConfigDeclSyntax.self)
                {
                    var terms: [Swift.String] = []
                    for other in declaration.clauses {
                        if other.id == clause.id {
                            if let condition = other.condition { terms.append(condition.trimmedDescription) }
                            break
                        }
                        if let condition = other.condition { terms.append("!(\(condition.trimmedDescription))") }
                    }
                    let text = terms.joined(separator: " && ")
                    parts.append(text)
                }
                current = parent
            }
            let ordered = parts.reversed()
            if ordered.count <= 1 { return ordered.first ?? "" }
            return ordered.map { $0.contains("&&") || $0.contains("||") ? "(\($0))" : $0 }.joined(separator: " && ")
        }
    }
#endif
