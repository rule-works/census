#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        enum Forwarding {}
    }

    extension Census.Reader.Walker.Forwarding {
        static func of(_ items: CodeBlockItemListSyntax?, parameters: [Swift.String]) -> Swift.String {
            guard let items, items.count == 1, let item = items.first else { return "" }
            let written: ExprSyntax? =
                if let statement = item.item.as(ReturnStmtSyntax.self) {
                    statement.expression
                } else {
                    item.item.as(ExprSyntax.self)
                }
            guard var expression = written else { return "" }
            while true {
                if let wrapped = expression.as(TryExprSyntax.self) {
                    expression = wrapped.expression
                } else if let wrapped = expression.as(AwaitExprSyntax.self) {
                    expression = wrapped.expression
                } else {
                    break
                }
            }
            guard let call = expression.as(FunctionCallExprSyntax.self), call.trailingClosure == nil else { return "" }
            let passed = Swift.Set(parameters)
            guard call.arguments.allSatisfy({ passes($0.expression, of: passed) }) else { return "" }
            var callee = call.calledExpression
            if let specialised = callee.as(GenericSpecializationExprSyntax.self) { callee = specialised.expression }
            let labels = Census.Reader.Walker.Signature.labels(call.arguments.map { $0.label?.text ?? "_" })
            if let reference = callee.as(DeclReferenceExprSyntax.self) {
                let name = Census.Reader.Walker.Visitor.strip(reference.baseName.text)
                return name.first?.isUppercase == true ? name + "|init" + labels : "|" + name + labels
            }
            guard let member = callee.as(MemberAccessExprSyntax.self), let base = member.base else { return "" }
            let name = Census.Reader.Walker.Visitor.strip(member.declName.baseName.text)
            let chain = type(base)
            if name.first?.isUppercase == true {
                return chain.isEmpty ? "" : chain + "." + name + "|init" + labels
            }
            return chain + "|" + name + labels
        }

        static func type(_ expression: ExprSyntax) -> Swift.String {
            if let specialised = expression.as(GenericSpecializationExprSyntax.self) { return type(specialised.expression) }
            if let reference = expression.as(DeclReferenceExprSyntax.self) {
                let name = Census.Reader.Walker.Visitor.strip(reference.baseName.text)
                return name.first?.isUppercase == true && name != "Self" ? name : ""
            }
            guard let member = expression.as(MemberAccessExprSyntax.self), let base = member.base else { return "" }
            let name = Census.Reader.Walker.Visitor.strip(member.declName.baseName.text)
            let outer = type(base)
            return name.first?.isUppercase == true && !outer.isEmpty ? outer + "." + name : ""
        }

        static func passes(_ argument: ExprSyntax, of parameters: Swift.Set<Swift.String>) -> Swift.Bool {
            var expression = argument
            if let reference = expression.as(InOutExprSyntax.self) { expression = reference.expression }
            if let reference = expression.as(DeclReferenceExprSyntax.self) {
                let name = Census.Reader.Walker.Visitor.strip(reference.baseName.text)
                return name == "self" || parameters.contains(name)
            }
            guard let member = expression.as(MemberAccessExprSyntax.self), let base = member.base?.as(DeclReferenceExprSyntax.self) else {
                return false
            }
            return base.baseName.text == "self"
        }
    }
#endif
