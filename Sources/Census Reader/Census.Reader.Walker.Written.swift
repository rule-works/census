#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        enum Written {}
    }

    extension Census.Reader.Walker.Written {
        static func states(_ items: CodeBlockItemListSyntax?) -> Swift.Bool {
            guard let items, items.count == 1, let item = items.first else { return false }
            if let macro = item.item.as(MacroExpansionDeclSyntax.self) {
                return macro.trailingClosure == nil && hasWords(Syntax(macro))
            }
            let written: ExprSyntax? =
                if let statement = item.item.as(ReturnStmtSyntax.self) {
                    statement.expression
                } else {
                    item.item.as(ExprSyntax.self)
                }
            guard let written else { return false }
            return isValue(written) && hasWords(Syntax(written))
        }

        static func isLiteral(_ expression: ExprSyntax?) -> Swift.Bool {
            guard let expression else { return false }
            if let negated = expression.as(PrefixOperatorExprSyntax.self) { return isLiteral(negated.expression) }
            if let string = expression.as(StringLiteralExprSyntax.self) { return string.segments.allSatisfy { $0.is(StringSegmentSyntax.self) } }
            return expression.is(IntegerLiteralExprSyntax.self) || expression.is(FloatLiteralExprSyntax.self)
                || expression.is(BooleanLiteralExprSyntax.self)
        }

        static func isValue(_ expression: ExprSyntax) -> Swift.Bool {
            if let wrapped = expression.as(TryExprSyntax.self) { return isValue(wrapped.expression) }
            if let wrapped = expression.as(AwaitExprSyntax.self) { return isValue(wrapped.expression) }
            if let macro = expression.as(MacroExpansionExprSyntax.self) { return macro.trailingClosure == nil }
            if let array = expression.as(ArrayExprSyntax.self) { return array.elements.allSatisfy { isValue($0.expression) } }
            if let dictionary = expression.as(DictionaryExprSyntax.self) {
                guard case .elements(let elements) = dictionary.content else { return true }
                return elements.allSatisfy { isValue($0.key) && isValue($0.value) }
            }
            if let call = expression.as(FunctionCallExprSyntax.self) {
                return call.trailingClosure == nil && Census.Reader.Walker.Logic.isStaticOrInitializer(call.calledExpression)
                    && call.arguments.allSatisfy { isValue($0.expression) }
            }
            if let string = expression.as(StringLiteralExprSyntax.self) {
                return string.segments.allSatisfy { segment in
                    segment.as(ExpressionSegmentSyntax.self)?.expressions.allSatisfy { isValue($0.expression) } ?? true
                }
            }
            return expression.is(MemberAccessExprSyntax.self)
                || expression.is(DeclReferenceExprSyntax.self) || expression.is(NilLiteralExprSyntax.self) || isLiteral(expression)
        }

        static func hasWords(_ node: Syntax) -> Swift.Bool {
            if let segment = node.as(StringSegmentSyntax.self) { return segment.content.text.contains(where: \.isLetter) }
            return node.children(viewMode: .sourceAccurate).contains(where: hasWords)
        }
    }
#endif
