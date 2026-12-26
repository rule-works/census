#if Reader
    internal import Census
    internal import SwiftSyntax

    extension Census.Reader.Walker {
        enum Synthesized {}
    }

    extension Census.Reader.Walker.Synthesized {
        private struct Shape {
            var stored: Swift.Set<Swift.String> = []
            var cases: [Swift.String: Swift.Int] = [:]
            var isEnum = false
        }

        static func isWritten(_ node: FunctionDeclSyntax, in owner: [Swift.String]) -> Swift.Bool? {
            let name = node.name.text
            let parameters = node.signature.parameterClause.parameters.map { ($0.secondName ?? $0.firstName).text }
            let isEquality = name == "==" && parameters.count == 2
            let isHash = name == "hash" && node.signature.parameterClause.parameters.map(\.firstName.text) == ["into"]
            guard isEquality || isHash else { return nil }
            guard let items = node.body?.statements, let shape = shape(of: owner, in: Syntax(node).root) else { return nil }
            if isEquality { return compares(items, parameters[0], parameters[1], shape) }
            return hashes(items, into: parameters[0], shape)
        }

        private static func shape(of owner: [Swift.String], in root: Syntax) -> Shape? {
            var path: [Swift.String] = []
            func find(_ node: Syntax) -> Shape? {
                var added = 0
                defer { path.removeLast(added) }
                if let declared = node.as(StructDeclSyntax.self) {
                    path.append(Census.Reader.Walker.Visitor.strip(declared.name.text))
                    added = 1
                    if path == owner { return structure(declared.memberBlock) }
                } else if let declared = node.as(EnumDeclSyntax.self) {
                    path.append(Census.Reader.Walker.Visitor.strip(declared.name.text))
                    added = 1
                    if path == owner { return enumeration(declared.memberBlock) }
                } else if let named = node.as(ClassDeclSyntax.self)?.name ?? node.as(ActorDeclSyntax.self)?.name {
                    path.append(Census.Reader.Walker.Visitor.strip(named.text))
                    added = 1
                } else if let extended = node.as(ExtensionDeclSyntax.self) {
                    let names = Census.Reader.Walker.Visitor.chain(extended.extendedType)?.1 ?? []
                    path += names
                    added = names.count
                }
                for child in node.children(viewMode: .sourceAccurate) {
                    if let found = find(child) { return found }
                }
                return nil
            }
            return find(root)
        }

        private static func structure(_ block: MemberBlockSyntax) -> Shape {
            var shape = Shape()
            for member in block.members {
                guard let variable = member.decl.as(VariableDeclSyntax.self) else { continue }
                if variable.modifiers.contains(where: { $0.name.text == "static" }) { continue }
                for binding in variable.bindings {
                    if let block = binding.accessorBlock, !isObserved(block) { continue }
                    guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
                    shape.stored.insert(Census.Reader.Walker.Visitor.strip(name))
                }
            }
            return shape
        }

        private static func isObserved(_ block: AccessorBlockSyntax) -> Swift.Bool {
            guard case .accessors(let list) = block.accessors else { return false }
            return list.allSatisfy { $0.accessorSpecifier.text == "willSet" || $0.accessorSpecifier.text == "didSet" }
        }

        private static func enumeration(_ block: MemberBlockSyntax) -> Shape {
            var shape = Shape(isEnum: true)
            for member in block.members {
                guard let declared = member.decl.as(EnumCaseDeclSyntax.self) else { continue }
                for element in declared.elements {
                    shape.cases[Census.Reader.Walker.Visitor.strip(element.name.text)] = element.parameterClause?.parameters.count ?? 0
                }
            }
            return shape
        }

        private static func only(_ items: CodeBlockItemListSyntax) -> ExprSyntax? {
            guard items.count == 1, let item = items.first?.item else { return nil }
            if let returned = item.as(ReturnStmtSyntax.self) { return returned.expression }
            if let statement = item.as(ExpressionStmtSyntax.self) { return statement.expression }
            return item.as(ExprSyntax.self)
        }

        private static func equalities(_ expression: ExprSyntax) -> [(ExprSyntax, ExprSyntax)]? {
            guard let sequence = expression.as(SequenceExprSyntax.self) else { return nil }
            let elements = Swift.Array(sequence.elements)
            guard elements.count % 4 == 3 else { return nil }
            var pairs: [(ExprSyntax, ExprSyntax)] = []
            for start in Swift.stride(from: 0, to: elements.count, by: 4) {
                guard elements[start + 1].as(BinaryOperatorExprSyntax.self)?.operator.text == "==" else { return nil }
                if start + 3 < elements.count, elements[start + 3].as(BinaryOperatorExprSyntax.self)?.operator.text != "&&" { return nil }
                pairs.append((elements[start], elements[start + 2]))
            }
            return pairs
        }

        private static func named(_ expression: ExprSyntax) -> Swift.String? {
            expression.as(DeclReferenceExprSyntax.self).map { Census.Reader.Walker.Visitor.strip($0.baseName.text) }
        }

        private static func property(_ expression: ExprSyntax, of base: Swift.String) -> Swift.String? {
            guard let access = expression.as(MemberAccessExprSyntax.self), let from = access.base, named(from) == base else { return nil }
            return Census.Reader.Walker.Visitor.strip(access.declName.baseName.text)
        }

        private static func truth(_ expression: ExprSyntax?) -> Swift.String? {
            expression?.as(BooleanLiteralExprSyntax.self)?.literal.text
        }

        private static func compares(
            _ items: CodeBlockItemListSyntax,
            _ left: Swift.String,
            _ right: Swift.String,
            _ shape: Shape
        ) -> Swift.Bool {
            guard let expression = only(items) else { return false }
            if shape.isEnum {
                guard let matched = expression.as(SwitchExprSyntax.self), let subject = matched.subject.as(TupleExprSyntax.self),
                    subject.elements.map({ named($0.expression) }) == [left, right]
                else { return false }
                return covers(matched, shape.cases)
            }
            if shape.stored.isEmpty { return truth(expression) == "true" }
            guard let pairs = equalities(expression) else { return false }
            var compared: Swift.Set<Swift.String> = []
            for (first, second) in pairs {
                guard let name = property(first, of: left), property(second, of: right) == name else { return false }
                compared.insert(name)
            }
            return compared == shape.stored
        }

        private static func covers(_ matched: SwitchExprSyntax, _ cases: [Swift.String: Swift.Int]) -> Swift.Bool {
            var seen: Swift.Set<Swift.String> = []
            for element in matched.cases {
                guard let branch = element.as(SwitchCaseSyntax.self), let body = only(branch.statements) else { return false }
                if branch.label.is(SwitchDefaultLabelSyntax.self) {
                    guard truth(body) == "false" else { return false }
                    continue
                }
                guard let label = branch.label.as(SwitchCaseLabelSyntax.self) else { return false }
                var bound: [(Swift.String, Swift.String)] = []
                for item in label.caseItems {
                    guard item.whereClause == nil,
                        let tuple = item.pattern.as(ExpressionPatternSyntax.self)?.expression.as(TupleExprSyntax.self),
                        tuple.elements.count == 2, let first = tuple.elements.first, let second = tuple.elements.last,
                        let one = pattern(first.expression), let other = pattern(second.expression), one.name == other.name,
                        one.bound.count == other.bound.count, cases[one.name] == one.bound.count
                    else { return false }
                    seen.insert(one.name)
                    bound = Swift.Array(Swift.zip(one.bound, other.bound))
                }
                if bound.isEmpty {
                    guard truth(body) == "true" else { return false }
                } else {
                    guard let pairs = equalities(body), pairs.count == bound.count,
                        Swift.zip(pairs, bound).allSatisfy({ named($0.0) == $1.0 && named($0.1) == $1.1 })
                    else { return false }
                }
            }
            return seen == Swift.Set(cases.keys)
        }

        private static func pattern(_ expression: ExprSyntax) -> (name: Swift.String, bound: [Swift.String])? {
            if let access = expression.as(MemberAccessExprSyntax.self) {
                return (Census.Reader.Walker.Visitor.strip(access.declName.baseName.text), [])
            }
            guard let call = expression.as(FunctionCallExprSyntax.self),
                let access = call.calledExpression.as(MemberAccessExprSyntax.self)
            else { return nil }
            var bound: [Swift.String] = []
            for argument in call.arguments {
                guard let binding = argument.expression.as(PatternExprSyntax.self)?.pattern.as(ValueBindingPatternSyntax.self),
                    let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text
                else { return nil }
                bound.append(Census.Reader.Walker.Visitor.strip(name))
            }
            return (Census.Reader.Walker.Visitor.strip(access.declName.baseName.text), bound)
        }

        private static func combined(_ item: CodeBlockItemSyntax, into hasher: Swift.String) -> ExprSyntax? {
            guard let call = item.item.as(FunctionCallExprSyntax.self),
                let access = call.calledExpression.as(MemberAccessExprSyntax.self), let base = access.base, named(base) == hasher,
                access.declName.baseName.text == "combine", call.arguments.count == 1
            else { return nil }
            return call.arguments.first?.expression
        }

        private static func hashes(_ items: CodeBlockItemListSyntax, into hasher: Swift.String, _ shape: Shape) -> Swift.Bool {
            if shape.isEnum {
                guard let matched = only(items)?.as(SwitchExprSyntax.self), named(matched.subject) == "self" else { return false }
                var seen: Swift.Set<Swift.String> = []
                for element in matched.cases {
                    guard let branch = element.as(SwitchCaseSyntax.self), let label = branch.label.as(SwitchCaseLabelSyntax.self),
                        label.caseItems.count == 1, let item = label.caseItems.first,
                        let expression = item.pattern.as(ExpressionPatternSyntax.self)?.expression, let found = pattern(expression)
                    else { return false }
                    guard shape.cases[found.name] == found.bound.count else { return false }
                    var left = Swift.Set(found.bound)
                    for statement in branch.statements {
                        guard let value = combined(statement, into: hasher) else { return false }
                        if value.is(IntegerLiteralExprSyntax.self) { continue }
                        guard let name = named(value), left.remove(name) != nil else { return false }
                    }
                    guard left.isEmpty else { return false }
                    seen.insert(found.name)
                }
                return seen == Swift.Set(shape.cases.keys)
            }
            var left = shape.stored
            for item in items {
                guard let value = combined(item, into: hasher), let name = named(value) ?? property(value, of: "self"),
                    left.remove(name) != nil
                else { return false }
            }
            return left.isEmpty
        }
    }
#endif
