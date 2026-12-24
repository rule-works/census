#if SQL
    extension Array where Element: Hashable {
        public var distinct: Self {
            var seen: Set<Element> = []
            return filter { seen.insert($0).inserted }
        }
    }
#endif
