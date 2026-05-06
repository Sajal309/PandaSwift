extension Series where T: NACheckable {

    public func isna() -> Series<Bool> {
        Series<Bool>(values.map(\.isNA), index: index.labels, name: name)
    }

    public func dropna() -> Series<T> {
        let filtered = values.filter { !$0.isNA }
        return Series(filtered, name: name)
    }

    public func fillna(_ value: T) -> Series<T> {
        Series(values.map { $0.isNA ? value : $0 }, index: index.labels, name: name)
    }
}
