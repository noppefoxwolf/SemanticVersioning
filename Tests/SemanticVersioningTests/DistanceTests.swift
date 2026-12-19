import Testing
@testable import SemanticVersioning

@Suite
struct DistanceTests {
    @Test
    func major() {
        let currentVersion = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 0
        )
        let newVersion = SemanticVersion(
            major: 2,
            minor: 5,
            patch: 0
        )
        let distance = currentVersion.distance(to: newVersion)
        #expect(distance == .major(1))
    }
    
    @Test
    func minor() {
        let currentVersion = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 0
        )
        let newVersion = SemanticVersion(
            major: 1,
            minor: 5,
            patch: 0
        )
        let distance = currentVersion.distance(to: newVersion)
        #expect(distance == .minor(5))
    }
    
    @Test
    func patch() {
        let currentVersion = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 9
        )
        let newVersion = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 22
        )
        let distance = currentVersion.distance(to: newVersion)
        #expect(distance == .patch(13))
    }
    
    @Test
    func same() {
        let currentVersion = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 0
        )
        let newVersion = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 0
        )
        let distance = currentVersion.distance(to: newVersion)
        #expect(distance == nil)
    }

    @Test
    func downgrade() {
        let current = SemanticVersion(major: 2, minor: 3, patch: 4)
        #expect(current.distance(to: SemanticVersion(major: 1, minor: 0, patch: 0)) == .major(-1))
        #expect(current.distance(to: SemanticVersion(major: 2, minor: 1, patch: 0)) == .minor(-2))
        #expect(current.distance(to: SemanticVersion(major: 2, minor: 3, patch: 1)) == .patch(-3))
    }

    @Test
    func preReleaseIgnored() {
        let pre = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha")
        let release = SemanticVersion(major: 1, minor: 0, patch: 0)
        #expect(pre.distance(to: release) == nil)
    }

    @Test
    func minorPrecedesPatch() {
        let current = SemanticVersion(major: 1, minor: 0, patch: 0)
        let target = SemanticVersion(major: 1, minor: 2, patch: 5)
        #expect(current.distance(to: target) == .minor(2))
    }

    @Test
    func buildMetadataIgnored() {
        let v1 = SemanticVersion(major: 1, minor: 0, patch: 0, build: "001")
        let v2 = SemanticVersion(major: 1, minor: 0, patch: 0, build: "002")
        #expect(v1.distance(to: v2) == nil)
    }
}
