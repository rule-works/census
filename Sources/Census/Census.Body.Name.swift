extension Census.Body {
    struct Name: Hashable, Sendable {
        let body: Census.Body
        let type: Census.Declaration.Path
    }
}
