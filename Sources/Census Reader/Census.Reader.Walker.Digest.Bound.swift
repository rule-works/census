#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker.Digest {
        final class Bound: SyntaxVisitor {
            var names: Swift.Set<Swift.String> = []

            init(_ declaration: Syntax) {
                super.init(viewMode: .sourceAccurate)
                walk(declaration)
            }

            private func bind(_ token: TokenSyntax) {
                names.insert(Census.Reader.Walker.Visitor.strip(token.text))
            }

            override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
                if let condition = node.parent?.as(OptionalBindingConditionSyntax.self), condition.initializer == nil { return .skipChildren }
                bind(node.identifier)
                return .skipChildren
            }

            override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
                bind(node.secondName ?? node.firstName)
                return .visitChildren
            }

            override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
                bind(node.secondName ?? node.firstName)
                return .visitChildren
            }

            override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
                bind(node.name)
                return .visitChildren
            }

            override func visit(_ node: ClosureCaptureSyntax) -> SyntaxVisitorContinueKind {
                if node.initializer != nil { bind(node.name) }
                return .visitChildren
            }

            override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
                bind(node.name)
                return .visitChildren
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                if node.parent?.is(CodeBlockItemSyntax.self) == true { bind(node.name) }
                return .visitChildren
            }
        }
    }
#endif
