#if SQL
    import Census
    import Optic
    import Tagged

    extension Tagged where Tag == Census.Repository, Underlying == String {
        static var lowercased: Optic<String, String, Self, Self>.Isomorphism.Partial<Never, Never> {
            .init(forward: { .init($0) }, backward: { $0.underlying.lowercased() })
        }
    }
#endif
