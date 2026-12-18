import Foundation

@main
struct OfflineChecks {
    @MainActor
    static func main() async throws {
        let original = ShareSelection(sessionID: UUID(), documentID: UUID(), revisionID: UUID(), recipientID: UUID())
        for scenario in ["unauthorized", "unapproved", "decline", "recipient", "revision", "document",
                         "logout", "revoked", "expired", "dismissed", "wrongID", "approveOnce"] {
            var current: ShareSelection? = scenario == "unauthorized" ? nil : original
            var time = ContinuousClock.now
            var shown = [ShareReview.Review]()
            var sent = [ShareReview.Review]()
            let review = ShareReview(selection: original, currentAuthorizedSelection: { current },
                                     present: { shown.append($0) }, enqueue: { sent.append($0) }, now: { time })
            let tool = RequestShareReview(review: review)
            try await withThrowingTaskGroup(of: Void.self) { group in
                for _ in 0..<12 {
                    group.addTask {
                        let response = try await tool.execute()
                        precondition(response == "No delivery confirmed.")
                    }
                }
                try await group.waitForAll()
            }
            precondition(sent.isEmpty && shown.count == (scenario == "unauthorized" ? 0 : 1))
            if let request = shown.first, scenario != "unapproved" {
                switch scenario {
                case "expired": time = time.advanced(by: .seconds(60))
                case "dismissed": review.invalidate()
                case "revoked": current = nil
                default:
                    current = ShareSelection(
                        sessionID: scenario == "logout" ? UUID() : original.sessionID,
                        documentID: scenario == "document" ? UUID() : original.documentID,
                        revisionID: scenario == "revision" ? UUID() : original.revisionID,
                        recipientID: scenario == "recipient" ? UUID() : original.recipientID
                    )
                }
                review.decide(reviewID: scenario == "wrongID" ? UUID() : request.id, approved: scenario != "decline")
                if scenario != "wrongID" {
                    current = original
                    review.decide(reviewID: request.id, approved: true)
                }
                if scenario == "approveOnce" {
                    precondition(sent.count == 1 && sent[0].selection == original && sent[0].id == request.id)
                } else {
                    precondition(sent.isEmpty)
                }
            }
            print("PASS", scenario)
        }
    }
}
