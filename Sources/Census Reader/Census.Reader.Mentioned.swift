#if Reader
    internal import Census
    internal import SwiftSyntax
    internal import Text

    extension Census.Reader {
        final class Mentioned: SyntaxVisitor {
            private let converter: SourceLocationConverter
            private var qualified: [Swift.String: Swift.Set<Swift.UInt>] = [:]
            private var bare: [Swift.String: Swift.Set<Swift.UInt>] = [:]
            private var bound: Swift.Set<Swift.String> = []

            init(tree: SourceFileSyntax) {
                converter = SourceLocationConverter(fileName: "", tree: tree)
                super.init(viewMode: .sourceAccurate)
            }

            var names: [(name: Swift.String, lines: [Text.Line.Number])] {
                var all = qualified
                for (name, lines) in bare where !bound.contains(name) { all[name, default: []].formUnion(lines) }
                return all.sorted { $0.key < $1.key }.map { name, lines in
                    (name, lines.sorted().map { Text.Line.Number($0) })
                }
            }

            override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
                .skipChildren
            }

            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                qualify(node.name)
                return .visitChildren
            }

            override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
                qualify(node.name)
                return .visitChildren
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                let name = Self.spelled(node.baseName)
                if node.parent?.is(MemberAccessExprSyntax.self) == true,
                    node.parent?.as(MemberAccessExprSyntax.self)?.declName.id == node.id
                {
                    qualify(node.baseName)
                } else if node.parent?.is(KeyPathPropertyComponentSyntax.self) == true || name.first?.isUppercase == true {
                    qualify(node.baseName)
                } else if !["self", "super", "_"].contains(name), name.first != "$" {
                    bare[name, default: []].insert(line(node.baseName))
                }
                return .visitChildren
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                if case .identifier = node.name.tokenKind { qualify(node.name) }
                return .visitChildren
            }

            override func visit(_ node: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
                qualify(node.macroName)
                return .visitChildren
            }

            override func visit(_ node: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind {
                qualify(node.macroName)
                return .visitChildren
            }

            override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
                bound.insert(Self.spelled(node.identifier))
                return .visitChildren
            }

            override func visit(_ node: FunctionParameterSyntax) -> SyntaxVisitorContinueKind {
                bound.insert(Self.spelled(node.secondName ?? node.firstName))
                return .visitChildren
            }

            override func visit(_ node: ClosureParameterSyntax) -> SyntaxVisitorContinueKind {
                bound.insert(Self.spelled(node.secondName ?? node.firstName))
                return .visitChildren
            }

            override func visit(_ node: ClosureShorthandParameterSyntax) -> SyntaxVisitorContinueKind {
                bound.insert(Self.spelled(node.name))
                return .visitChildren
            }

            private func qualify(_ token: TokenSyntax) {
                let name = Self.spelled(token)
                guard name != "Self", name != "_" else { return }
                qualified[name, default: []].insert(line(token))
            }

            private func line(_ token: TokenSyntax) -> Swift.UInt {
                Swift.UInt(token.startLocation(converter: converter).line)
            }

            static func spelled(_ token: TokenSyntax) -> Swift.String {
                Census.Reader.Walker.Visitor.strip(token.text)
            }
        }
    }
#endif
