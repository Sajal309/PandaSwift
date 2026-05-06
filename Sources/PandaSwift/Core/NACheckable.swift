public protocol NACheckable {
    var isNA: Bool { get }
}

extension Double: NACheckable {
    public var isNA: Bool { isNaN }
}

extension Float: NACheckable {
    public var isNA: Bool { isNaN }
}

extension Int: NACheckable {
    public var isNA: Bool { false }
}

extension Int32: NACheckable {
    public var isNA: Bool { false }
}

extension String: NACheckable {
    public var isNA: Bool { isEmpty }
}

extension Bool: NACheckable {
    public var isNA: Bool { false }
}
