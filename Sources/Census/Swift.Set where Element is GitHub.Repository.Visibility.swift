public import GitHub

extension Swift.Set where Element == GitHub.Repository.Visibility {
    public static var every: Self { [.public, .private, .internal] }

    public var isEvery: Swift.Bool { isSuperset(of: Self.every) }
}
