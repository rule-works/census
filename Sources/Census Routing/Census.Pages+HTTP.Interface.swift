#if IETF_RFC_9110
    public import Census
    public import HTTP
    public import HTTP_Router_Interface
    public import HTTP_Router_JSON
    public import JSON

    extension Census.Pages: HTTP.Interface {}

    extension Census.Pages.Worklist: HTTP.Operation {}
    extension Census.Pages.Findings: HTTP.Operation {}
    extension Census.Pages.Runs: HTTP.Operation {}
    extension Census.Pages.Checks: HTTP.Operation {}
    extension Census.Pages.Lint: HTTP.Operation {}
    extension Census.Pages.Rules: HTTP.Operation {}
    extension Census.Pages.Sweeps: HTTP.Operation {}
    extension Census.Pages.Plans: HTTP.Operation {}
    extension Census.Pages.Harness: HTTP.Operation {}
    extension Census.Pages.Loosenings: HTTP.Operation {}
    extension Census.Pages.Sites: HTTP.Operation {}
    extension Census.Pages.Mentions: HTTP.Operation {}
    extension Census.Pages.Traits: HTTP.Operation {}
    extension Census.Pages.Burden: HTTP.Operation {}
    extension Census.Pages.Counts: HTTP.Operation {}
    extension Census.Pages.Ready: HTTP.Operation {}
    extension Census.Pages.Waits: HTTP.Operation {}
    extension Census.Pages.Results: HTTP.Operation {}
    extension Census.Pages.Days: HTTP.Operation {}
    extension Census.Pages.Catalogue: HTTP.Operation {}
    extension Census.Pages.Entry: HTTP.Operation {}
    extension Census.Pages.Status: HTTP.Operation {}
    extension Census.Pages.Placement: HTTP.Operation {}
    extension Census.Pages.Thinning: HTTP.Operation {}
    extension Census.Pages.Shapes: HTTP.Operation {}
    extension Census.Pages.Locks: HTTP.Operation {}
    extension Census.Pages.Namesakes: HTTP.Operation {}
    extension Census.Pages.Settled: HTTP.Operation {}
    extension Census.Pages.Roles: HTTP.Operation {}
    extension Census.Pages.Symbols: HTTP.Operation {}
    extension Census.Pages.Declarations: HTTP.Operation {}
    extension Census.Pages.Coverage: HTTP.Operation {}
    extension Census.Pages.Conformances: HTTP.Operation {}
    extension Census.Pages.Tests: HTTP.Operation {}
    extension Census.Pages.Comparison: HTTP.Operation {}
    extension Census.Pages.Gaps: HTTP.Operation {}
    extension Census.Pages.Unused: HTTP.Operation {}
#endif
