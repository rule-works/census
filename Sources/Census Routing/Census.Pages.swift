#if IETF_RFC_9110
    public import Census
    public import GitHub_API

    extension Census.Pages {
        public static var root: Swift.String {
            Page.worklist(nil).address
        }

        public static func address(worklist repository: Census.Repository.ID?, run: Census.Run.ID? = nil) -> Swift.String {
            (repository.map { Page.repository($0, run) } ?? .worklist(run)).address
        }

        public static func address(
            catalogue stated: Census.Repository.Class?,
            name: Swift.String? = nil,
            platform: Census.Catalogue.Platform? = nil,
            order: Census.Catalogue.Order? = nil,
            organization: GitHub.API.Owner.Login? = nil
        ) -> Swift.String {
            Page.catalogue(stated, name, .init(organization: organization, platform: platform, order: order == .name ? nil : order)).address
        }
    }
#endif
