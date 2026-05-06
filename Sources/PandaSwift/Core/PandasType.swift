import Foundation

public protocol PandasType: Equatable, Hashable, CustomStringConvertible {
    static var dtype: DType { get }
}

public protocol PandasNumeric: PandasType {
    var doubleValue: Double { get }
}

extension Int: PandasNumeric {
    public static var dtype: DType { .int64(nullable: false) }
    public var doubleValue: Double { Double(self) }
}

extension Int64: PandasNumeric {
    public static var dtype: DType { .int64(nullable: false) }
    public var doubleValue: Double { Double(self) }
}

extension Int32: PandasNumeric {
    public static var dtype: DType { .int32(nullable: false) }
    public var doubleValue: Double { Double(self) }
}

extension Double: PandasNumeric {
    public static var dtype: DType { .float64(nullable: false) }
    public var doubleValue: Double { self }
}

extension Float: PandasNumeric {
    public static var dtype: DType { .float32(nullable: false) }
    public var doubleValue: Double { Double(self) }
}

extension Bool: PandasType {
    public static var dtype: DType { .bool(nullable: false) }
}

extension String: PandasType {
    public static var dtype: DType { .string(nullable: false) }
}

extension Date: PandasType {
    public static var dtype: DType { .datetime(unit: .nanosecond, timezone: nil) }
}
