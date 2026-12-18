// Initial reference implementation for an app target. No transport or persistence.
import Foundation
import SpeziLLMOpenAI

/// All values come from trusted app state. The revision must identify immutable content.
struct ShareSelection: Equatable, Sendable {
    let sessionID: UUID
    let documentID: UUID
    let revisionID: UUID
    let recipientID: UUID
}

/// Create one instance per user-initiated sharing flow. Never reuse it across sessions.
@MainActor
final class ShareReview {
    struct Review: Sendable {
        let id: UUID
        let selection: ShareSelection
    }

    private enum State { case ready, pending(UUID), closed }
    private var state = State.ready
    private let selection: ShareSelection
    private let currentAuthorizedSelection: () -> ShareSelection?
    private let present: (Review) -> Void
    private let enqueue: (Review) -> Void
    private let now: () -> ContinuousClock.Instant
    private let expires: ContinuousClock.Instant

    init(selection: ShareSelection,
         currentAuthorizedSelection: @escaping () -> ShareSelection?,
         present: @escaping (Review) -> Void,
         enqueue: @escaping (Review) -> Void,
         now: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now }) {
        self.selection = selection
        self.currentAuthorizedSelection = currentAuthorizedSelection
        self.present = present
        self.enqueue = enqueue
        self.now = now
        self.expires = now().advanced(by: .seconds(60))
    }

    fileprivate func requestReview() {
        guard case .ready = state else { return }
        state = .closed
        guard !Task.isCancelled, now() < expires,
              currentAuthorizedSelection() == selection else { return }
        let review = Review(id: UUID(), selection: selection)
        state = .pending(review.id)
        present(review)
    }

    /// Call from the trusted app UI only. Never register this method as an LLM tool.
    func decide(reviewID: UUID, approved: Bool) {
        guard case .pending(let expected) = state, expected == reviewID else { return }
        state = .closed  // Consume before any callback, even on denial.
        guard approved, !Task.isCancelled, now() < expires,
              currentAuthorizedSelection() == selection else { return }
        enqueue(Review(id: expected, selection: selection))
    }

    /// Call on logout, dismissal, cancellation, or any change in selection or authority.
    func invalidate() { state = .closed }
}

/// The model can request a review only. The response reveals no approval or record data.
struct RequestShareReview: LLMFunction {
    static let name = "request_share_review"
    static let description = "Ask the app to review a share. This does not send anything."
    let review: ShareReview

    func execute() async throws -> String? {
        await review.requestReview()
        return "No delivery confirmed."
    }
}
