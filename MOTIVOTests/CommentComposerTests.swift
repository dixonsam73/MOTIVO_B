import XCTest
@testable import Etudes

/// The foot of the Comments page (seen on the iPad, 2026-11-29): an author
/// with nobody to reply to had a field whose Send could never work, and a
/// send the server refused said nothing.
final class CommentComposerTests: XCTestCase {

    func testAnyoneButTheAuthorAlwaysHasTheField() {
        for known in [true, false] {
            for count in [0, 1, 5] {
                XCTAssertEqual(CommentComposerRules.offer(isAuthor: false, commentsKnown: known, commenterCount: count), .field)
            }
        }
    }

    func testTheAuthorIsToldThereAreNoCommentsUntilSomeoneComments() {
        XCTAssertEqual(CommentComposerRules.offer(isAuthor: true, commentsKnown: true, commenterCount: 0), .noCommentsYet)
        XCTAssertEqual(CommentComposerRules.offer(isAuthor: true, commentsKnown: true, commenterCount: 1), .field)
        XCTAssertEqual(CommentComposerRules.offer(isAuthor: true, commentsKnown: true, commenterCount: 4), .field)
    }

    /// Before the comments have been fetched the author is shown neither:
    /// "No comments yet" must not flash over a post that has some.
    func testTheAuthorIsShownNothingUntilTheCommentsAreKnown() {
        XCTAssertEqual(CommentComposerRules.offer(isAuthor: true, commentsKnown: false, commenterCount: 0), .nothing)
    }

    func testThePageUsesTheRuleAndSaysWhenASendFails() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("MOTIVO/CommentsView.swift"), encoding: .utf8)

        XCTAssertTrue(source.contains("if composerOffer != .nothing {\n                composer"))
        XCTAssertTrue(source.contains("if composerOffer == .noCommentsYet {\n                Text(\"No comments yet\")"))
        XCTAssertTrue(source.contains("commentsKnown: postID == nil || backendStore.lastFetchAt != nil"))

        // Every way a comment is sent to the server reports a failure.
        let send = try XCTUnwrap(source.range(of: "    private func send() {"))
        let body = String(source[send.lowerBound...])
        XCTAssertEqual(body.components(separatedBy: "case .failure:").count - 1, 3)
        XCTAssertEqual(body.components(separatedBy: "handleFailedSend()").count - 1, 3)
        XCTAssertFalse(body.contains("case .failure:\n                            break"))
        XCTAssertTrue(source.contains("moderation.messageTitle = \"Couldn’t Post\"\n        moderation.message = \"Please try again.\""))
    }
}
