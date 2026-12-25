import XCTest
@testable import RokuReady

final class SubnetTests: XCTestCase {
    func testCandidateGenerationCoversSlash24AndSkipsSelf() {
        let candidates = Subnet.candidateIPv4Addresses(for: "192.168.1.42")
        XCTAssertEqual(candidates.count, 253)
        XCTAssertEqual(candidates.first, "192.168.1.1")
        XCTAssertEqual(candidates.last, "192.168.1.254")
        XCTAssertFalse(candidates.contains("192.168.1.42"))
        XCTAssertFalse(candidates.contains("192.168.1.0"))
        XCTAssertFalse(candidates.contains("192.168.1.255"))
        XCTAssertTrue(candidates.contains("192.168.1.1"))
        XCTAssertTrue(candidates.contains("192.168.1.254"))
    }

    func testCandidateGenerationRejectsInvalidAddresses() {
        XCTAssertTrue(Subnet.candidateIPv4Addresses(for: "not-an-ip").isEmpty)
        XCTAssertTrue(Subnet.candidateIPv4Addresses(for: "192.168.1").isEmpty)
        XCTAssertTrue(Subnet.candidateIPv4Addresses(for: "192.168.1.999").isEmpty)
    }

    func testValidIPv4() {
        XCTAssertTrue(Subnet.isValidIPv4("10.0.0.8"))
        XCTAssertFalse(Subnet.isValidIPv4("10.0.0"))
        XCTAssertFalse(Subnet.isValidIPv4("256.0.0.1"))
    }
}
