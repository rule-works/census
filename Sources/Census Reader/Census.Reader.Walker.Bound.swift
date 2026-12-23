#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        /// The names bound around a reference, so that a local or a member named like a function is not taken for it.
        struct Bound {
            private var held: [SyntaxIdentifier: Swift.Set<Swift.String>] = [:]
        }
    }

    extension Census.Reader.Walker.Bound {
        mutating func binds(_ name: Swift.String, around node: Syntax) -> Swift.Bool {
            var current = node
            var outermost: Syntax?
            while let parent = current.parent {
                if let block = parent.as(MemberBlockSyntax.self), Self.declares(name, in: block) { return true }
                if outermost == nil, parent.is(MemberBlockItemSyntax.self) || parent.parent?.parent?.is(SourceFileSyntax.self) == true,
                    !Census.Reader.Walker.Visitor.local(parent)
                {
                    outermost = parent
                }
                current = parent
            }
            return names(in: outermost ?? current).contains(name)
        }

        private mutating func names(in node: Syntax) -> Swift.Set<Swift.String> {
            if let names = held[node.id] { return names }
            let collector = Collector(viewMode: .sourceAccurate)
            collector.walk(node)
            held[node.id] = collector.names
            return collector.names
        }

        private static func declares(_ name: Swift.String, in block: MemberBlockSyntax) -> Swift.Bool {
            block.members.contains { member in
                if let function = member.decl.as(FunctionDeclSyntax.self) {
                    return Census.Reader.Walker.Visitor.strip(function.name.text) == name
                }
                return member.decl.as(VariableDeclSyntax.self)?.bindings.contains { binding in
                    binding.pattern.as(IdentifierPatternSyntax.self)
                        .map { Census.Reader.Walker.Visitor.strip($0.identifier.text) == name } ?? false
                } ?? false
            }
        }
    }

    extension Census.Reader.Walker.Bound {
        private final class Collector: SyntaxVisitor {
            var names: Swift.Set<Swift.String> = []

            override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
                add(node.identifier)
            }

            override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
                add(node.secondName ?? node.firstName)
            }

            override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
                add(node.secondName ?? node.firstName)
            }

            override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
                add(node.name)
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                if Census.Reader.Walker.Visitor.local(Syntax(node)) { names.insert(Census.Reader.Walker.Visitor.strip(node.name.text)) }
                return .visitChildren
            }

            private func add(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
                names.insert(Census.Reader.Walker.Visitor.strip(token.text))
                return .visitChildren
            }
        }
    }
#endif
