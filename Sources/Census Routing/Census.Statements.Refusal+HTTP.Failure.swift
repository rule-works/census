#if IETF_RFC_9110
    public import Census
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON

    extension Census.Statements.Refusal: HTTP.Failure {
        public static func unreachable(_ error: any Swift.Error) -> Self {
            .init(kind: .passing, reason: "census could not be reached just now; try again")
        }

        public static func unreadable(_ error: HTTP.Router.Error) -> Self {
            .init(kind: .failed, reason: "census gave an answer that cannot be read")
        }
    }
#endif
