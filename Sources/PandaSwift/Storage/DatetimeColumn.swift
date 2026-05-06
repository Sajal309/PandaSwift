import Foundation

public final class DatetimeColumn: ColumnProtocol {
    public let name: String?
    public let dtype: DType
    public private(set) var storage: ColumnStorage<Date>

    public var count: Int { storage.count }

    public init(values: [Date], name: String? = nil,
                unit: DateTimeUnit = .nanosecond, timezone: String? = nil,
                validity: [Bool]? = nil) {
        self.name = name
        self.dtype = .datetime(unit: unit, timezone: timezone)
        if let v = validity {
            self.storage = ColumnStorage(values: values, validity: v)
        } else {
            self.storage = ColumnStorage(values: values)
        }
    }

    public func scalar(at position: Int) -> PandasScalar {
        guard position >= 0, position < count else { return .missing }
        guard storage.validity[position] else { return .missing }
        return .datetime(storage.values[position])
    }

    public func isna() -> [Bool] { storage.isna() }

    public func take(_ positions: [Int]) -> AnySeries {
        let taken = storage.take(positions)
        return AnySeries(DatetimeColumn(values: taken.values, name: name,
                                        validity: taken.validity))
    }

    public func filter(mask: [Bool]) -> AnySeries {
        let filtered = storage.filter(mask: mask)
        return AnySeries(DatetimeColumn(values: filtered.values, name: name,
                                        validity: filtered.validity))
    }

    public func fillna(_ value: PandasScalar) -> AnySeries {
        guard let fillVal = value.dateValue else { return AnySeries(self) }
        let filled = storage.fillna(fillVal)
        return AnySeries(DatetimeColumn(values: filled.values, name: name,
                                        validity: filled.validity))
    }

    public func dropna() -> AnySeries {
        let dropped = storage.dropna()
        return AnySeries(DatetimeColumn(values: dropped.values, name: name,
                                        validity: dropped.validity))
    }

    public func reorder(_ indices: [Int]) -> AnySeries {
        let reordered = storage.reorder(indices)
        return AnySeries(DatetimeColumn(values: reordered.values, name: name,
                                        validity: reordered.validity))
    }

    public func astype(_ targetDtype: DType) throws -> AnySeries {
        var resultValues: [PandasScalar] = []
        for i in 0..<count {
            if !storage.validity[i] {
                resultValues.append(.missing)
            } else {
                resultValues.append(try .datetime(storage.values[i]).asType(targetDtype))
            }
        }
        return AnySeries.fromScalars(resultValues, name: name, dtype: targetDtype)
    }

    public func toValues() -> [PandasScalar] {
        (0..<count).map { scalar(at: $0) }
    }
}

extension DatetimeColumn: CustomStringConvertible {
    public var description: String { storage.description }
}
