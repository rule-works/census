#if IETF_RFC_9110
    public import Census
    public import GitHub_API
    import Product_Macro
    import Tagged

    extension Census.Pages.Page {
        @Memberwise
        public struct Shown: Swift.Hashable, Swift.Sendable {
            @Default(nil) public let organization: GitHub.API.Owner.Login?
            @Default(nil) public let platform: Census.Catalogue.Platform?
            @Default(nil) public let order: Census.Catalogue.Order?
        }
    }
#endif
