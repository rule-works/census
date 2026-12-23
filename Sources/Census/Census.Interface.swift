public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census {
    @Coded
    @Memberwise
    public struct Interface: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID
        public let platform: String
        public let run: String
        public let at: Time.Instant
        public let symbols: [Symbol]
    }
}

extension Census.Interface {
    public var modules: [String] {
        var seen: Set<String> = []
        return symbols.map(\.module).filter { seen.insert($0).inserted }
    }

    public var text: String {
        var lines: [String] = []
        for module in modules {
            if !lines.isEmpty { lines.append("") }
            lines.append("module " + module)
            for symbol in symbols where symbol.module == module {
                lines.append("")
                lines.append(symbol.name + " (" + symbol.kind + ")")
                lines.append("    " + symbol.declaration)
                for conformance in symbol.conformances {
                    lines.append("    conforms to " + conformance)
                }
            }
        }
        return lines.joined(separator: "\n")
    }
}

extension Census.Interface: JSON.Coded {}
