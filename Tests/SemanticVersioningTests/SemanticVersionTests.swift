import Testing
import Foundation
@testable import SemanticVersioning

@Suite
struct SemanticVersionTests {
    
    @Test
    func testCodable() async throws {
        let json = ##"{"semanticVersion":"1.2.0-alpha.11+feddcc"}"##
        struct Version: Codable {
            let semanticVersion: SemanticVersion
        }
        let jsonDecoder = JSONDecoder()
        let decoded = try jsonDecoder.decode(Version.self, from: Data(json.utf8))
        #expect(decoded.semanticVersion.major == 1)
        #expect(decoded.semanticVersion.minor == 2)
        #expect(decoded.semanticVersion.patch == 0)
        #expect(decoded.semanticVersion.preRelease?.identifiers == ["alpha", "11"])
        #expect(decoded.semanticVersion.build == "feddcc")
        
        let jsonEncoder = JSONEncoder()
        let encoded = try jsonEncoder.encode(decoded)
        let encodedJSON = String(data: encoded, encoding: .utf8)!
        #expect(encodedJSON == json)

        let invalidJSON = ##"{"semanticVersion":"invalid"}"##
        do {
            _ = try jsonDecoder.decode(Version.self, from: Data(invalidJSON.utf8))
            Issue.record("Expected DecodingError.dataCorrupted")
        } catch DecodingError.dataCorrupted(let context) {
            #expect(context.codingPath.map(\.stringValue) == ["semanticVersion"])
        } catch {
            Issue.record("Expected DecodingError.dataCorrupted, got \(error)")
        }

        // Round-trip without preRelease or build
        let plainJSON = ##"{"semanticVersion":"0.0.0"}"##
        let decodedPlain = try jsonDecoder.decode(Version.self, from: Data(plainJSON.utf8))
        #expect(decodedPlain.semanticVersion == .zero)
        let encodedPlain = try jsonEncoder.encode(decodedPlain)
        #expect(String(data: encodedPlain, encoding: .utf8) == plainJSON)
    }

    @Test
    func testZero() {
        #expect(SemanticVersion.zero == SemanticVersion(major: 0, minor: 0, patch: 0))
    }
    
    @Test
    func testEqual() async throws {
        let v100_A = SemanticVersion(major: 1, minor: 0, patch: 0)
        let v100_B = SemanticVersion(major: 1, minor: 0, patch: 0)
        #expect(v100_A == v100_B)
    }
    
    @Test
    func testOrder() async throws {
        //  1.0.0 < 2.0.0 < 2.1.0 < 2.1.1
        let v100 = SemanticVersion(
            major: 1,
            minor: 0,
            patch: 0
        )
        let v200 = SemanticVersion(
            major: 2,
            minor: 0,
            patch: 0
        )
        let v210 = SemanticVersion(
            major: 2,
            minor: 1,
            patch: 0
        )
        let v211 = SemanticVersion(
            major: 2,
            minor: 1,
            patch: 1
        )

        #expect(v100 < v200)
        #expect(v200 < v210)
        #expect(v210 < v211)
        #expect(!(v211 < v210))
        #expect(!(v210 < v200))
        #expect(!(v200 < v100))
    }
    
    @Test
    func testWrongOrder() async throws {
        //  1.2.0 < 2.0.0 < 2.0.1 < 2.1.0
        let v120 = SemanticVersion(
            major: 1,
            minor: 2,
            patch: 0
        )
        let v200 = SemanticVersion(
            major: 2,
            minor: 0,
            patch: 0
        )
        let v201 = SemanticVersion(
            major: 2,
            minor: 0,
            patch: 1
        )
        let v210 = SemanticVersion(
            major: 2,
            minor: 1,
            patch: 0
        )
        
        #expect(v120 < v200)
        #expect(v200 < v201)
        #expect(v201 < v210)
        #expect(!(v210 < v201))
        #expect(!(v201 < v200))
        #expect(!(v200 < v120))
    }
    
    @Test
    func testPreReleasedOrder() async throws {
        // 1.0.0-alpha < 1.0.0 < 1.0.1-alpha
        let v100Alpha = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha")
        let v100 = SemanticVersion(major: 1, minor: 0, patch: 0)
        let v101Alpha = SemanticVersion(major: 1, minor: 0, patch: 1, preRelease: "alpha")
        #expect(v100 > v100Alpha)
        #expect(v101Alpha > v100)
        #expect(v101Alpha > v100Alpha)
        
        #expect(!(v100 < v100Alpha))
        #expect(!(v101Alpha < v100))
        #expect(!(v101Alpha < v100Alpha))
    }
    
    @Test
    func testAsciiPreReleasedOrder() async throws {
        let v100Alpha = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha")
        let v100Alpha1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha.1")
        let v100AlphaBeta = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha.beta")
        let v100Beta = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "beta")
        let v100Beta2 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "beta.2")
        let v100Beta11 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "beta.11")
        let v100RC1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "rc.1")
        let v100 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: nil)
        #expect(v100 > v100RC1)
        #expect(v100RC1 > v100Beta11)
        #expect(v100Beta11 > v100Beta2)
        #expect(v100Beta2 > v100Beta)
        #expect(v100Beta > v100AlphaBeta)
        #expect(v100AlphaBeta > v100Alpha1)
        #expect(v100Alpha1 > v100Alpha)
    }
    
    @Test
    func testInvalidVersion() async throws {
        let invalidVersion = "1.0.0.0"
        let decoder = SemanticVersioningDecoder()
        #expect(throws: (any Error).self, performing: {
            try decoder.decode(from: invalidVersion)
        })
    }

    @Test
    func testPreReleaseComparisonEdgeCases() {
        // 1.0.0-beta > 1.0.0-alpha.1 (must compare identifiers left-to-right before count)
        let beta = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "beta")
        let alpha1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha.1")
        #expect(alpha1 < beta)
        #expect(!(beta < alpha1))

        // 1.0.0-1.1 < 1.0.0-1.2 (equal numeric identifiers must continue to next identifier)
        let num1_1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "1.1")
        let num1_2 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "1.2")
        #expect(num1_1 < num1_2)
        #expect(!(num1_2 < num1_1))

        // 1.0.0-beta.1 > 1.0.0-alpha.2 (string lhs > rhs must stop and return false)
        let beta1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "beta.1")
        let alpha2 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha.2")
        #expect(alpha2 < beta1)
        #expect(!(beta1 < alpha2))

        // 1.0.0-1 < 1.0.0-alpha (numeric < alphanumeric)
        let num1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "1")
        let alpha = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha")
        #expect(num1 < alpha)
        #expect(!(alpha < num1))

        // Equal pre-releases are not less than each other
        #expect(!(alpha < alpha))

        // Hyphen-prefixed identifiers are alphanumeric, not negative numbers
        let zero = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "0")
        let dash1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "-1")
        let dash2 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "-2")
        let dashDash = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "--")
        #expect(zero < dash1)
        #expect(!(dash1 < zero))
        #expect(dash1 < dash2)
        #expect(!(dash2 < dash1))
        #expect(dashDash < dash1)
        #expect(!(dash1 < dashDash))

        // Numeric identifiers larger than Int.max
        let huge1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "99999999999999999999")
        let huge2 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "100000000000000000000")
        #expect(huge1 < huge2)
        #expect(!(huge2 < huge1))
        #expect(huge2 < alpha)
        #expect(!(alpha < huge2))

        // Empty preRelease / build strings are normalized to nil
        let emptyPre = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "", build: "")
        let plain = SemanticVersion(major: 1, minor: 0, patch: 0)
        #expect(emptyPre == plain)
        #expect(!(emptyPre < plain))
        #expect(!(plain < emptyPre))
        #expect(emptyPre.preRelease == nil)
        #expect(emptyPre.build == nil)

        // Dot-only preRelease strings have no identifiers and should normalize to nil
        let dotPre = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: ".")
        let dotsPre = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "...")
        #expect(dotPre.preRelease == nil)
        #expect(dotsPre.preRelease == nil)
        #expect(dotPre == plain)
        #expect(!(dotPre < plain))
        #expect(!(plain < dotPre))

        // Comparable / Equatable consistency for leading-zero numeric pre-release identifiers
        let leadingZero = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "01")
        let normalOne = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "1")
        #expect(!(leadingZero < normalOne))
        #expect(!(normalOne < leadingZero))
        #expect(leadingZero == normalOne)

        // Numeric "0" pre-release boundary
        let preZero = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "0")
        let preOne = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "1")
        #expect(preZero < preOne)
        #expect(!(preOne < preZero))
        #expect(!(preZero < preZero))
        #expect(preZero == SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "0"))

        // ASCII sort order: '-' < '0' < 'A' < 'Z' < 'a'
        let asciiDash = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "-")
        let ascii0a = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "0a")
        let asciiUpperA = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "A")
        let asciiUpperZ = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "Z")
        let asciiLowerA = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "a")
        #expect(asciiDash < ascii0a)
        #expect(ascii0a < asciiUpperA)
        #expect(asciiUpperA < asciiUpperZ)
        #expect(asciiUpperZ < asciiLowerA)
    }

    @Test
    func testBuildMetadataIgnoredInEqualityAndPrecedence() {
        let v1 = SemanticVersion(major: 1, minor: 0, patch: 0, build: "build1")
        let v2 = SemanticVersion(major: 1, minor: 0, patch: 0, build: "build2")
        let v3 = SemanticVersion(major: 1, minor: 0, patch: 0)
        #expect(v1 == v2)
        #expect(v1 == v3)
        #expect(!(v1 < v2))
        #expect(!(v2 < v1))

        let pre1 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha", build: "001")
        let pre2 = SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "alpha", build: "002")
        #expect(pre1 == pre2)
        #expect(!(pre1 < pre2))
        #expect(!(pre2 < pre1))
    }

    @Test
    func testEncoder() {
        let encoder = SemanticVersioningEncoder()
        #expect(encoder.encode(SemanticVersion(major: 1, minor: 2, patch: 3)) == "1.2.3")
        #expect(encoder.encode(SemanticVersion(major: 1, minor: 2, patch: 3, preRelease: "alpha.1")) == "1.2.3-alpha.1")
        #expect(encoder.encode(SemanticVersion(major: 1, minor: 2, patch: 3, build: "20130313")) == "1.2.3+20130313")
        #expect(encoder.encode(SemanticVersion(major: 1, minor: 2, patch: 3, preRelease: "beta", build: "exp.sha")) == "1.2.3-beta+exp.sha")
        // Empty preRelease / build should not emit trailing "-" or "+"
        #expect(encoder.encode(SemanticVersion(major: 1, minor: 2, patch: 3, preRelease: "", build: "")) == "1.2.3")
    }
}

