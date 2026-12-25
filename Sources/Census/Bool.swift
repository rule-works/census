import Time

extension Bool {
    init(unread kind: Census.Check.Kind, state: Census.Check.State, detail: String, at: Time.Instant) {
        guard state == .green || state == .red else {
            self = false
            return
        }
        switch kind {
        case .settings: self = at.seconds < Census.Check.Kind.settingsChanged.seconds
        case .readme: self = state == .red && detail.split(separator: ", ").allSatisfy { $0.hasPrefix("README-INTERFACE-STALE ") }

        case .conformances:
            let found = Int(counted: "possible and missing", in: detail) + Int(counted: "declared and inferred", in: detail)
            self = found == 0 && Int(counted: "not asked", in: detail) > 0

        case .linux, .macos, .windows, .embedded, .linuxRelease, .linuxDefault, .allocations, .validate, .hops, .hidden, .interface, .coverage, .laws,
            .ios, .tvos, .watchos, .visionos, .lint, .growth, .replay:
            self = false
        }
    }
}

extension Bool {
    init(condition: Swift.String, requires trait: Swift.String) {
        var terms: [Swift.Substring] = []
        var depth = 0
        var start = condition.startIndex
        var isAlternative = false
        for index in condition.indices {
            switch condition[index] {
            case "(": depth += 1
            case ")": depth -= 1

            case "&" where depth == 0:
                terms.append(condition[start..<index])
                start = condition.index(after: index)

            case "|" where depth == 0: isAlternative = true
            default: break
            }
        }
        terms.append(condition[start...])
        self =
            !isAlternative
            && terms.contains { term in
                let text = Swift.String(term.drop { $0 == " " }.reversed().drop { $0 == " " }.reversed())
                guard text.first == "(", text.last == ")" else { return text == trait }
                return Bool(condition: Swift.String(text.dropFirst().dropLast()), requires: trait)
            }
    }
}
