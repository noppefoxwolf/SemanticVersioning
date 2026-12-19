public struct SemanticVersioningEncoder: Sendable {
    public init() {}
    
    public func encode(_ semanticVersion: SemanticVersion) -> String {
        var value: String = ""
        let versionCore = [
            semanticVersion.major,
            semanticVersion.minor,
            semanticVersion.patch
        ].map({ String($0) }).joined(separator: ".")
        value += versionCore
        if let preRelease = semanticVersion.preRelease, !preRelease.identifiers.isEmpty {
            value += "-" + preRelease.identifiers.joined(separator: ".")
        }
        if let build = semanticVersion.build, !build.isEmpty {
            value += "+" + build
        }
        return value
    }
}
