#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker.Passages {
        final class Blocks: SyntaxVisitor {
            var lists: [CodeBlockItemListSyntax] = []

            override func visit(_ node: CodeBlockItemListSyntax) -> SyntaxVisitorContinueKind {
                lists.append(node)
                return .visitChildren
            }
        }
    }
#endif
