import XCTest

enum AsyncTestUtilities {
    static func eventually(
        timeout: TimeInterval = 1,
        pollInterval: TimeInterval = 0.05,
        file: StaticString = #file,
        line: UInt = #line,
        _ condition: @escaping () throws -> Bool
    ) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if try condition() {
                return
            }
            try await Task.sleep(nanoseconds: UInt64(pollInterval * 1_000_000_000))
        }
        XCTFail("Condition not fulfilled within \(timeout) seconds", file: file, line: line)
    }
}
