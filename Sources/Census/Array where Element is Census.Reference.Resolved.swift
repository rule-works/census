import Cardinal

extension Array where Element == Census.Reference.Resolved {
    public init(counted all: [Census.Reference.Resolved]) {
        var places: [Element: Int] = [:]
        var merged: [Element] = []
        for element in all {
            var key = element
            key.count = 1
            if let place = places[key] {
                merged[place].count += element.count
            } else {
                places[key] = merged.count
                merged.append(element)
            }
        }
        self = merged
    }
}
