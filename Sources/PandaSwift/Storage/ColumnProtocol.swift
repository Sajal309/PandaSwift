public protocol ColumnProtocol: AnyObject {
    var name: String? { get }
    var dtype: DType { get }
    var count: Int { get }

    func scalar(at position: Int) -> PandasScalar
    func isna() -> [Bool]
    func take(_ positions: [Int]) -> AnySeries
    func filter(mask: [Bool]) -> AnySeries
    func fillna(_ value: PandasScalar) -> AnySeries
    func dropna() -> AnySeries
    func reorder(_ indices: [Int]) -> AnySeries
    func astype(_ dtype: DType) throws -> AnySeries
    func toValues() -> [PandasScalar]
}
