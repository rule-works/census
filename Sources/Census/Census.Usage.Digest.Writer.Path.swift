import Package
import Tagged

extension Census.Usage.Digest.Writer {
    struct Path {
        let whole: Census.Usage.Symbol
        let last: Census.Usage.Symbol?
        let prefixes: [(path: Census.Usage.Symbol, text: String)]
    }
}
