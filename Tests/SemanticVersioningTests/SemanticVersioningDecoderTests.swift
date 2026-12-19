import Testing
@testable import SemanticVersioning

@Suite
struct SemanticVersioningDecoderTests {
    
    @Test
    func testExample() throws {
        let string = "1.0.0"
        let version = try SemanticVersioningDecoder().decode(from: string)
        #expect(version.major == 1)
        #expect(version.minor == 0)
        #expect(version.patch == 0)
    }
    
    @Test
    func testInitialVersion() throws {
        let string = "0.0.0"
        let version = try SemanticVersioningDecoder().decode(from: string)
        #expect(version.major == 0)
        #expect(version.minor == 0)
        #expect(version.patch == 0)
    }
    
    @Test
    func testPreRelease() throws {
        let cases: [(String, [Substring])] = [
            ("1.0.0-alpha", ["alpha"]),
            ("1.0.0-alpha.1", ["alpha", "1"]),
            ("1.0.0-0.3.7", ["0", "3", "7"]),
            ("1.0.0-x.7.z.92", ["x", "7", "z", "92"]),
            ("1.0.0-x-y-z.--", ["x-y-z", "--"]),
            ("1.0.0-01a", ["01a"]),
            ("1.0.0--1", ["-1"]),
            ("0.0.0-0", ["0"]),
            ("1.0.0-0.0", ["0", "0"]),
            ("1.0.0-0a", ["0a"]),
            ("1.0.0---", ["--"]),
        ]
        for (versionString, expectedIdentifiers) in cases {
            let version = try SemanticVersioningDecoder().decode(from: versionString)
            #expect(version.preRelease?.identifiers == expectedIdentifiers)
        }
    }
    
    @Test
    func testBuild() throws {
        let cases: [(String, String)] = [
            ("1.0.0-alpha+001", "001"),
            ("1.0.0+20130313144700", "20130313144700"),
            ("1.0.0-beta+exp.sha.5114f85", "exp.sha.5114f85"),
            ("1.0.0+21AF26D3----117B344092BD", "21AF26D3----117B344092BD"),
            ("1.0.0+00", "00"),
            ("1.0.0+build-pre", "build-pre"),
        ]
        for (versionString, expectedBuild) in cases {
            let version = try SemanticVersioningDecoder().decode(from: versionString)
            #expect(version.build == expectedBuild)
        }
        let buildWithHyphen = try SemanticVersioningDecoder().decode(from: "1.0.0+build-pre")
        #expect(buildWithHyphen.preRelease == nil)
        #expect(buildWithHyphen.build == "build-pre")
    }

    @Test
    func testIntMaxVersion() throws {
        let version = try SemanticVersioningDecoder().decode(from: "\(Int.max).\(Int.max).\(Int.max)")
        #expect(version.major == Int.max)
        #expect(version.minor == Int.max)
        #expect(version.patch == Int.max)
    }
    
    @Test
    func testInvalidSemantics() throws {
        let invalidVersions = [
            "",
            "v1.2.3",
            "1.0",
            "01.0.0",
            "1.01.0",
            "1.0.01",
            "-1.0.0",
            " 1.0.0",
            "1.0.0 ",
            "1.0.0\n",
            "1.0.0-01",
            "1.0.0-",
            "1.0.0+",
            "1.0.0-a..b",
            "1.0.0-.a",
            "1.0.0-a.",
            "1.0.0+a..b",
            "1.0.0+.a",
            "1.0.0+a.",
            "1.0.0-a_b",
            "1.0.0+a_b",
            "1.0.0-a b",
            "1.0.0+a b",
            "1.0.0-a\nb",
            "1.0.0-a+b+c",
            "1.0.0-a１",
            "1.0.0+１",
            "1.0.1０",
            "99999999999999999999.0.0",
            "0.99999999999999999999.0",
            "0.0.99999999999999999999",
        ]
        let decoder = SemanticVersioningDecoder()
        for invalid in invalidVersions {
            do {
                _ = try decoder.decode(from: invalid)
                Issue.record("Expected '\(invalid)' to fail decoding")
            } catch DecodingError.dataCorrupted {
                // expected
            } catch {
                Issue.record("Expected DecodingError.dataCorrupted for '\(invalid)', got \(error)")
            }
        }
    }
}

