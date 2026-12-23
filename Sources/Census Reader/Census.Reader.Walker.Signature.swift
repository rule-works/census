#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        struct Signature {
            var kind: Census.Member.Kind
            var name: Swift.String
            var generics: [Swift.String] = []
            var parameters: [Swift.String] = []
            var names: [Swift.String] = []
            var defaults: [Swift.String] = []
            var async = false
            var thrown = ""
            var result = ""
            var stored = false
            var mutating = false
            var logic = false
            var writtenOut = false
            var literal = false
            var digest = ""
            var passes = ""
        }
    }

    extension Census.Reader.Walker.Signature {
        init(_ node: FunctionDeclSyntax) {
            let list = node.signature.parameterClause.parameters
            self.init(kind: .func, name: Self.name(node))
            generics = Census.Reader.Walker.Visitor.names(node.genericParameterClause)
            parameters = Self.types(list)
            names = Self.names(list)
            defaults = Self.defaults(list)
            effects(node.signature.effectSpecifiers)
            result = node.signature.returnClause.map { Self.written($0.type) } ?? ""
            logic = Census.Reader.Walker.Logic.holds(node.body?.statements, property: false)
            writtenOut = logic && Census.Reader.Walker.Written.states(node.body?.statements)
            digest = logic ? Census.Reader.Walker.Digest.of(node.body?.statements) : ""
            passes = Census.Reader.Walker.Forwarding.of(node.body?.statements, parameters: names)
        }

        init(_ node: InitializerDeclSyntax) {
            let list = node.signature.parameterClause.parameters
            self.init(kind: .`init`, name: Self.name(node))
            generics = Census.Reader.Walker.Visitor.names(node.genericParameterClause)
            parameters = Self.types(list)
            names = Self.names(list)
            defaults = Self.defaults(list)
            effects(node.signature.effectSpecifiers)
            logic = Census.Reader.Walker.Logic.holds(node.body?.statements, property: false)
            digest = logic ? Census.Reader.Walker.Digest.of(node.body?.statements) : ""
        }

        init(_ node: SubscriptDeclSyntax) {
            let list = node.parameterClause.parameters
            self.init(kind: .subscript, name: Self.name(node))
            generics = Census.Reader.Walker.Visitor.names(node.genericParameterClause)
            parameters = Self.types(list)
            names = Self.names(list)
            defaults = Self.defaults(list)
            result = Self.written(node.returnClause.type)
            accessors(node.accessorBlock)
            stored = false
            logic = Census.Reader.Walker.Logic.holds(Census.Reader.Walker.Logic.getter(node.accessorBlock), property: true)
            writtenOut = logic && Census.Reader.Walker.Written.states(Census.Reader.Walker.Logic.getter(node.accessorBlock))
            digest = logic ? Census.Reader.Walker.Digest.of(Census.Reader.Walker.Logic.getter(node.accessorBlock)) : ""
        }

        init(_ binding: PatternBindingSyntax, in node: VariableDeclSyntax) {
            self.init(kind: node.bindingSpecifier.tokenKind == .keyword(.let) ? .let : .var, name: Self.name(binding))
            accessors(binding.accessorBlock)
            let body = Self.body(binding)
            logic = Census.Reader.Walker.Logic.holds(body, property: binding.initializer?.value.is(ClosureExprSyntax.self) != true)
            writtenOut = logic && Census.Reader.Walker.Written.states(body)
            literal = node.bindingSpecifier.tokenKind == .keyword(.let) && Census.Reader.Walker.Written.isLiteral(binding.initializer?.value)
            digest = logic ? Census.Reader.Walker.Digest.of(body) : ""
            passes = stored ? "" : Census.Reader.Walker.Forwarding.of(body, parameters: [])
            if let written = binding.typeAnnotation {
                result = Self.written(written.type)
            } else if binding.initializer == nil {
                var passed = false
                for other in node.bindings {
                    if other.id == binding.id {
                        passed = true
                    } else if passed, let written = other.typeAnnotation {
                        result = Self.written(written.type)
                        break
                    } else if passed, other.initializer != nil {
                        break
                    }
                }
            }
        }

        init(_ element: EnumCaseElementSyntax) {
            self.init(kind: .case, name: Self.name(element))
            let list = element.parameterClause?.parameters
            parameters = list?.map { Self.written($0.type) } ?? []
            names = list?.map { ($0.secondName ?? $0.firstName).map { Self.strip($0.text) } ?? "_" } ?? []
            defaults = list?.map { $0.defaultValue.map { Self.spaced($0.value.trimmedDescription) } ?? "" } ?? []
        }
    }

    extension Census.Reader.Walker.Signature {
        static func body(_ binding: PatternBindingSyntax) -> CodeBlockItemListSyntax? {
            binding.initializer?.value.as(ClosureExprSyntax.self)?.statements ?? Census.Reader.Walker.Logic.getter(binding.accessorBlock)
        }

        static func name(_ node: FunctionDeclSyntax) -> Swift.String {
            let list = node.signature.parameterClause.parameters
            let written =
                if case .identifier = node.name.tokenKind {
                    list.map(\.firstName.text)
                } else {
                    list.map { _ in "_" }
                }
            return strip(node.name.text) + labels(written)
        }

        static func name(_ node: InitializerDeclSyntax) -> Swift.String {
            "init" + labels(node.signature.parameterClause.parameters.map(\.firstName.text))
        }

        static func name(_ node: SubscriptDeclSyntax) -> Swift.String {
            "subscript" + labels(node.parameterClause.parameters.map { $0.secondName == nil ? "_" : $0.firstName.text })
        }

        static func name(_ binding: PatternBindingSyntax) -> Swift.String {
            binding.pattern.as(IdentifierPatternSyntax.self).map { strip($0.identifier.text) } ?? binding.pattern.trimmedDescription
        }

        static func name(_ element: EnumCaseElementSyntax) -> Swift.String {
            strip(element.name.text)
        }

        static func strip(_ text: Swift.String) -> Swift.String {
            Census.Reader.Walker.Visitor.strip(text)
        }

        static func labels(_ labels: [Swift.String]) -> Swift.String {
            "(" + labels.map { strip($0) + ":" }.joined() + ")"
        }

        static func written(_ type: TypeSyntax) -> Swift.String {
            spaced(type.trimmedDescription)
        }

        static func spaced(_ text: Swift.String) -> Swift.String {
            text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        }

        static func names(_ list: FunctionParameterListSyntax) -> [Swift.String] {
            list.map { strip(($0.secondName ?? $0.firstName).text) }
        }

        static func defaults(_ list: FunctionParameterListSyntax) -> [Swift.String] {
            list.map { $0.defaultValue.map { spaced($0.value.trimmedDescription) } ?? "" }
        }

        static func types(_ list: FunctionParameterListSyntax) -> [Swift.String] {
            list.map { written($0.type) + ($0.ellipsis == nil ? "" : "...") }
        }

        mutating func effects(_ specifiers: (some EffectSpecifiersSyntax)?) {
            Self.effects(&self, specifiers)
        }

        mutating func accessors(_ block: AccessorBlockSyntax?) {
            Self.accessors(&self, block)
        }

        static func effects(_ signature: inout Self, _ specifiers: (some EffectSpecifiersSyntax)?) {
            guard let specifiers else { return }
            signature.async = specifiers.asyncSpecifier != nil
            if let clause = specifiers.throwsClause {
                signature.thrown = clause.type.map(Self.written) ?? clause.throwsSpecifier.text
            }
        }

        static func accessors(_ signature: inout Self, _ block: AccessorBlockSyntax?) {
            guard let block else {
                signature.stored = true
                return
            }
            guard case .accessors(let list) = block.accessors else { return }
            signature.stored = list.allSatisfy { ["willSet", "didSet"].contains($0.accessorSpecifier.text) }
            for accessor in list where accessor.accessorSpecifier.text == "get" {
                signature.effects(accessor.effectSpecifiers)
                if accessor.modifiers.contains(where: { $0.name.text == "mutating" }) { signature.mutating = true }
            }
        }
    }
#endif
