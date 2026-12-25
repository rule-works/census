#if Site
    import Census
    import Census_API
    import Census_Routing
    import Operation

    extension Census.Pages.Call {
        var dated: Census.Age.Question {
            switch self {
            case .worklist(let call): .init(run: call.input.run, repository: call.input.repository)
            case .findings(let call): .init(run: call.input.run)
            case .checks(let call): .init(repository: call.input.repository)
            case .lint(let call): .init(repository: call.input.repository)
            case .rules(let call): .init(repository: call.input.repository)
            case .harness(let call): .init(repository: call.input.repository)
            case .loosenings(let call): .init(repository: call.input.repository)
            case .sites(let call): .init(repository: call.input.repository)
            case .mentions: .init()
            case .traits(let call): .init(run: call.input.run, repository: call.input.repository)
            case .burden(let call): .init(run: call.input.run, repository: call.input.repository)
            case .counts(let call): .init(repository: call.input.repository)
            case .ready(let call): .init(repository: call.input.repository)
            case .results(let call): .init(repository: call.input.repository)
            case .days(let call): .init(repository: call.input.repository)
            case .entry(let call): .init(repository: call.input.repository)
            case .placement(let call): .init(repository: call.input.repository)
            case .thinning(let call): .init(run: call.input.run, repository: call.input.repository)
            case .shapes(let call): .init(run: call.input.run, repository: call.input.repository)
            case .locks(let call): .init(run: call.input.run, repository: call.input.repository)
            case .namesakes(let call): .init(run: call.input.run, repository: call.input.atom)
            case .settled(let call): .init(run: call.input.run, repository: call.input.repository)
            case .roles(let call): .init(run: call.input.run)
            case .symbols(let call): .init(repository: call.input.repository)
            case .coverage(let call): .init(repository: call.input.repository)
            case .conformances(let call): .init(repository: call.input.repository)
            case .tests(let call): .init(repository: call.input.repository)
            case .comparison(let call): .init(repository: call.input.repository)
            case .gaps(let call): .init(repository: call.input.repository)
            case .unused(let call): .init(repository: call.input.repository)
            case .runs, .sweeps, .plans, .waits, .catalogue, .status, .declarations: .init()
            }
        }
    }
#endif
