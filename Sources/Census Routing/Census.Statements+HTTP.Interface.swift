#if IETF_RFC_9110
    public import Census
    public import HTTP
    public import HTTP_Router
    public import HTTP_Router_Interface

    extension Census.Statements: HTTP.Interface {
        public static var segments: HTTP.Segments { .init(["repositories", "statements"]) }
    }
#endif
