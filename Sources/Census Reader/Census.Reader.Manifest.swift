#if Reader
    internal import Census
    internal import Package_Manager
    internal import Package_Manager_Model

    extension Census.Reader {
        struct Manifest: Sendable {
            var id: Census.Package.ID
            var repository: Census.Repository.ID
            var evaluation: Package.Manifest.Evaluation
            var sources: [Sources]
        }
    }
#endif
