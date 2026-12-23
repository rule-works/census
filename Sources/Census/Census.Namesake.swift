public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro
public import Tagged

extension Census {
    @Coded
    @Memberwise
    public struct Namesake: Hashable, Sendable {
        public let atom: Census.Repository.ID
        public let repository: Census.Repository.ID
        public let path: Census.Declaration.Path
        public let kind: Census.Declaration.Kind
        @Default(false) public let sharesShape: Bool
        @Default(nil) public let verdict: Census.Verdict?
    }
}

extension Census.Namesake {
    public static let support: [String] = ["error", "options", "context"]

    public static func ordered(_ namesakes: [Self]) -> [Self] {
        namesakes.sorted { left, right in
            let (a, b) = (
                [left.atom.underlying, left.repository.underlying, left.path.description],
                [right.atom.underlying, right.repository.underlying, right.path.description]
            )
            for (x, y) in zip(a, b) where x != y { return x.utf8.lexicographicallyPrecedes(y.utf8) }
            return false
        }
    }

    public static func judged(_ namesakes: [Self], by verdicts: [Census.Verdict]) -> [Self] {
        var held: [String: Census.Verdict] = [:]
        for verdict in verdicts where verdict.report == .namesake { held[verdict.key] = verdict }
        return namesakes.map { entry in
            Self(
                atom: entry.atom,
                repository: entry.repository,
                path: entry.path,
                kind: entry.kind,
                sharesShape: entry.sharesShape,
                verdict: held[Census.Verdict.key(namesake: entry.repository, path: entry.path)]
            )
        }
    }

    public static func filtered(
        _ namesakes: [Self],
        hiding hidden: (Census.Repository.ID) -> Bool,
        atom: Census.Repository.ID? = nil
    ) -> [Self] {
        let lowered = atom?.underlying.lowercased()
        return namesakes.filter { entry in
            guard !hidden(entry.repository), !hidden(entry.atom) else { return false }
            if let lowered { return entry.atom.underlying.lowercased() == lowered }
            return true
        }
    }
}

extension Census.Namesake: JSON.Coded {}
