public import GitHub_API

extension Swift.Set where Element == GitHub.API.Repository.Visibility {
    public static var every: Self { [.public, .private, .internal] }

    public var isEvery: Swift.Bool { isSuperset(of: Self.every) }
}
