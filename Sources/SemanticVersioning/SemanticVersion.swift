public struct SemanticVersion: Codable, Sendable {
    public init(major: Int, minor: Int, patch: Int, preRelease: String? = nil, build: String? = nil) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.preRelease = preRelease.flatMap {
            let parsed = PreRelease(identifier: $0)
            return parsed.identifiers.isEmpty ? nil : parsed
        }
        self.build = build.flatMap { $0.isEmpty ? nil : $0 }
    }
    
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let versionString = try container.decode(String.self)
        self = try SemanticVersioningDecoder().decode(from: versionString, codingPath: decoder.codingPath)
    }
    
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        let value = SemanticVersioningEncoder().encode(self)
        try container.encode(value)
    }
    
    public var major: Int
    public var minor: Int
    public var patch: Int
    public var preRelease: PreRelease?
    public var build: String?
}

public struct PreRelease: Sendable {
    public init(identifier: String) {
        self.identifiers = identifier.split(separator: ".")
    }
    
    public var identifiers: [Substring]
}

extension SemanticVersion: Equatable {
    public static func == (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        lhs.major == rhs.major &&
        lhs.minor == rhs.minor &&
        lhs.patch == rhs.patch &&
        lhs.preRelease == rhs.preRelease
    }
}

extension SemanticVersion: Comparable {
    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major {
            return lhs.major < rhs.major // 1.0.0 < 2.0.0
        }
        if lhs.minor != rhs.minor {
            return lhs.minor < rhs.minor // 1.1.0 < 1.2.0
        }
        if lhs.patch != rhs.patch {
            return lhs.patch < rhs.patch // 1.0.0 < 1.0.1
        }
        switch (lhs.preRelease, rhs.preRelease) {
        case (nil, _):
            return false // 1.0.0 > 1.0.0-alpha
        case (_?, nil):
            return true // 1.0.0-alpha < 1.0.0
        case (let lhsPreRelease?, let rhsPreRelease?):
            return lhsPreRelease < rhsPreRelease // 1.0.0-alpha < 1.0.0-alpha.1
        }
    }
}

extension PreRelease: Equatable {
    public static func == (lhs: PreRelease, rhs: PreRelease) -> Bool {
        guard lhs.identifiers.count == rhs.identifiers.count else { return false }
        for (lhsID, rhsID) in zip(lhs.identifiers, rhs.identifiers) {
            let lhsIsNumeric = !lhsID.isEmpty && lhsID.allSatisfy(\.isASCIIDigit)
            let rhsIsNumeric = !rhsID.isEmpty && rhsID.allSatisfy(\.isASCIIDigit)
            switch (lhsIsNumeric, rhsIsNumeric) {
            case (true, true):
                if lhsID.drop(while: { $0 == "0" }) != rhsID.drop(while: { $0 == "0" }) {
                    return false
                }
            case (false, false):
                if lhsID != rhsID {
                    return false
                }
            default:
                return false
            }
        }
        return true
    }
}

extension PreRelease: Comparable {
    public static func < (lhs: PreRelease, rhs: PreRelease) -> Bool {
        let lhsIDs = lhs.identifiers
        let rhsIDs = rhs.identifiers
        for (lhsID, rhsID) in zip(lhsIDs, rhsIDs) {
            let lhsIsNumeric = !lhsID.isEmpty && lhsID.allSatisfy(\.isASCIIDigit)
            let rhsIsNumeric = !rhsID.isEmpty && rhsID.allSatisfy(\.isASCIIDigit)
            switch (lhsIsNumeric, rhsIsNumeric) {
            case (true, false):
                // 1.0.0-1 < 1.0.0-alpha
                return true
            case (false, true):
                // 1.0.0-alpha > 1.0.0-1
                return false
            case (true, true):
                // 1.0.0-1 < 1.0.0-2 (compare numerically without Int overflow)
                let lhsTrimmed = lhsID.drop(while: { $0 == "0" })
                let rhsTrimmed = rhsID.drop(while: { $0 == "0" })
                if lhsTrimmed.count != rhsTrimmed.count {
                    return lhsTrimmed.count < rhsTrimmed.count
                }
                if lhsTrimmed != rhsTrimmed {
                    return lhsTrimmed < rhsTrimmed
                }
            case (false, false):
                // 1.0.0-alpha < 1.0.0-beta
                if lhsID != rhsID {
                    return lhsID < rhsID
                }
            }
        }
        return lhsIDs.count < rhsIDs.count // 1.0.0-alpha < 1.0.0-alpha.1
    }
}

private extension Character {
    var isASCIIDigit: Bool {
        guard let asciiValue else { return false }
        return asciiValue >= 48 && asciiValue <= 57
    }
}

public extension SemanticVersion {
    static var zero: SemanticVersion { .init(major: 0, minor: 0, patch: 0) }
}
