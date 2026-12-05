import XCTest
@testable import Runner

class RunnerTests: XCTestCase {
  func testSharedReceiptsAreClaimedOnceAndKeepOriginalBytes() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let source = root.appendingPathComponent("test.pdf")
    let bytes = Data("%PDF-1.7".utf8)
    try bytes.write(to: source)
    let directory = root.appendingPathComponent("shared_intake")
    let extensionInbox = SharedReceiptInbox(directory: directory)
    let runnerInbox = SharedReceiptInbox(directory: directory)

    try extensionInbox.stage(source, mimeType: "application/pdf", fileName: "test.pdf", extraFileCount: 1)
    try extensionInbox.stage(source, mimeType: "application/pdf", fileName: "second.pdf", extraFileCount: 0)

    let first = try XCTUnwrap(runnerInbox.takeNext())
    let second = try XCTUnwrap(runnerInbox.takeNext())
    XCTAssertEqual(Set([first["fileName"] as? String, second["fileName"] as? String]), ["test.pdf", "second.pdf"])
    for payload in [first, second] {
      let path = try XCTUnwrap(payload["path"] as? String)
      XCTAssertEqual(try Data(contentsOf: URL(fileURLWithPath: path)), bytes)
      XCTAssertEqual(payload["mimeType"] as? String, "application/pdf")
    }
    XCTAssertNil(runnerInbox.takeNext())
  }
}
