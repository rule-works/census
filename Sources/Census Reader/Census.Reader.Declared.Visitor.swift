#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Declared {
        final class Visitor: SyntaxVisitor {
            var found: Swift.Set<Census.Reader.Declared> = []
            let converter: SourceLocationConverter

            init(tree: SourceFileSyntax) {
                converter = SourceLocationConverter(fileName: "", tree: tree)
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                record(Census.Reader.Walker.Signature.name(node), at: node.name, body: node.body?.statements)
                return .visitChildren
            }

            override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
                record(Census.Reader.Walker.Signature.name(node), at: node.initKeyword, body: node.body?.statements)
                return .visitChildren
            }

            override func visit(_ node: SubscriptDeclSyntax) -> SyntaxVisitorContinueKind {
                record(
                    Census.Reader.Walker.Signature.name(node),
                    at: node.subscriptKeyword,
                    body: Census.Reader.Walker.Logic.getter(node.accessorBlock)
                )
                return .visitChildren
            }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                for binding in node.bindings {
                    record(
                        Census.Reader.Walker.Signature.name(binding),
                        at: binding,
                        body: binding.initializer?.value.as(ClosureExprSyntax.self)?.statements
                            ?? Census.Reader.Walker.Logic.getter(binding.accessorBlock)
                    )
                }
                return .visitChildren
            }

            func record(_ name: Swift.String, at node: some SyntaxProtocol, body: CodeBlockItemListSyntax?) {
                guard let body, Self.isValue(body) else { return }
                found.insert(.init(line: Swift.UInt(node.startLocation(converter: converter).line), name: name))
            }
        }
    }

    extension Census.Reader.Declared.Visitor {
        static func isValue(_ items: CodeBlockItemListSyntax) -> Swift.Bool {
            guard items.count == 1, let item = items.first else { return false }
            if let statement = item.item.as(ReturnStmtSyntax.self) { return statement.expression.map(isValue) ?? false }
            if let expression = item.item.as(ExprSyntax.self) { return isValue(expression) }
            if let statement = item.item.as(ExpressionStmtSyntax.self) { return isValue(statement.expression) }
            return false
        }

        static func isValue(_ expression: ExprSyntax) -> Swift.Bool {
            if expression.is(IntegerLiteralExprSyntax.self) || expression.is(FloatLiteralExprSyntax.self)
                || expression.is(BooleanLiteralExprSyntax.self) || expression.is(NilLiteralExprSyntax.self)
                || expression.is(StringLiteralExprSyntax.self) || expression.is(RegexLiteralExprSyntax.self)
            {
                return true
            }
            if let array = expression.as(ArrayExprSyntax.self) {
                return array.elements.allSatisfy { isValue($0.expression) }
            }
            if let dictionary = expression.as(DictionaryExprSyntax.self) {
                guard case .elements(let elements) = dictionary.content else { return true }
                return elements.allSatisfy { isValue($0.key) && isValue($0.value) }
            }
            if let tuple = expression.as(TupleExprSyntax.self) {
                return tuple.elements.allSatisfy { isValue($0.expression) }
            }
            if let prefix = expression.as(PrefixOperatorExprSyntax.self) { return isValue(prefix.expression) }
            if let sequence = expression.as(SequenceExprSyntax.self) {
                return sequence.elements.allSatisfy { $0.is(BinaryOperatorExprSyntax.self) || isValue($0) }
            }
            if let member = expression.as(MemberAccessExprSyntax.self) { return isName(member) }
            if let reference = expression.as(DeclReferenceExprSyntax.self) { return isType(reference.baseName.text) }
            if let specialized = expression.as(GenericSpecializationExprSyntax.self) { return isValue(specialized.expression) }
            if let call = expression.as(FunctionCallExprSyntax.self) {
                guard call.trailingClosure == nil, isValue(call.calledExpression) else { return false }
                return call.arguments.allSatisfy { isValue($0.expression) }
            }
            if let selection = expression.as(SwitchExprSyntax.self) {
                return selection.cases.allSatisfy { element in
                    guard let clause = element.as(SwitchCaseSyntax.self) else { return false }
                    return isValue(clause.statements)
                }
            }
            return false
        }

        static func isName(_ member: MemberAccessExprSyntax) -> Swift.Bool {
            guard let base = member.base else { return true }
            if let inner = base.as(MemberAccessExprSyntax.self) { return isName(inner) }
            if let specialized = base.as(GenericSpecializationExprSyntax.self) { return isValue(specialized.expression) }
            guard let reference = base.as(DeclReferenceExprSyntax.self) else { return false }
            return isType(reference.baseName.text)
        }

        static func isType(_ text: Swift.String) -> Swift.Bool {
            Census.Reader.Walker.Logic.isType(text)
        }
    }
#endif
