extension Census {
    enum Platforms {}
}

extension Census.Platforms {
    static let all: Set<String> = [
        "Windows", "Linux", "Android", "WASI", "FreeBSD", "OpenBSD", "macOS", "iOS", "tvOS", "watchOS", "visionOS",
    ]

    static let modules: [String: Set<String>] = [
        "WinSDK": ["Windows"],
        "Glibc": ["Linux"],
        "Musl": ["Linux"],
        "Android": ["Android"],
        "WASILibc": ["WASI"],
        "Darwin": ["macOS", "iOS", "tvOS", "watchOS", "visionOS"],
    ]

    static func disjoint(_ first: String, _ second: String) -> Bool {
        admitted(first).isDisjoint(with: admitted(second))
    }

    static func admitted(_ condition: String) -> Set<String> {
        var admitted = all
        for conjunct in split(condition[...], by: "&&") {
            admitted.formIntersection(platforms(conjunct) ?? all)
        }
        return admitted
    }

    static func platforms(_ term: Substring) -> Set<String>? {
        let term = trimmed(term)
        let alternatives = split(term, by: "||")
        if alternatives.count > 1 {
            var union: Set<String> = []
            for alternative in alternatives {
                guard let held = platforms(alternative) else { return nil }
                union.formUnion(held)
            }
            return union
        }
        if split(term, by: "&&").count > 1 { return nil }
        if term.hasPrefix("!") {
            return platforms(term.dropFirst()).map { all.subtracting($0) }
        }
        if term.first == "(", term.last == ")" {
            return platforms(term.dropFirst().dropLast())
        }
        if term.hasPrefix("os("), term.last == ")" { return [String(term.dropFirst(3).dropLast())] }
        if term.hasPrefix("canImport("), term.last == ")" { return modules[String(term.dropFirst(10).dropLast())] }
        return nil
    }

    static func trimmed(_ term: Substring) -> Substring {
        var term = term
        while term.first?.isWhitespace == true { term.removeFirst() }
        while term.last?.isWhitespace == true { term.removeLast() }
        return term
    }

    static func split(_ text: Substring, by separator: String) -> [Substring] {
        var parts: [Substring] = []
        var depth = 0
        var start = text.startIndex
        var index = text.startIndex
        while index < text.endIndex {
            if text[index] == "(" {
                depth += 1
            } else if text[index] == ")" {
                depth -= 1
            } else if depth == 0, text[index...].hasPrefix(separator) {
                parts.append(text[start..<index])
                index = text.index(index, offsetBy: separator.count)
                start = index
                continue
            }
            index = text.index(after: index)
        }
        parts.append(text[start...])
        return parts
    }
}
