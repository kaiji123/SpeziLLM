# Review before sharing

Initial app-side example for Stanford SpeziLLM maintainers. This is a proposed design with a mock queue. It has no network transport, clinical data or persistent storage.

A model can request review of a share the user has already started. Even if untrusted text influences the model, the tool cannot choose a recipient, supply content, approve delivery or retrieve the approval result.

## Integrating the example

1. Add only ShareReview.swift to the app target that imports SpeziLLMOpenAI. Keep OfflineChecks.swift out of the app because it has its own entry point.
2. On a user-initiated sharing flow, build a ShareSelection from trusted app state. Use a new session ID per login. Bind the revision ID to the exact immutable document the user will preview. Never accept these IDs from the model.
3. Create ShareReview on the main actor. The currentAuthorizedSelection callback must synchronously read trusted state, return nil on missing or stale permission, and have no side effects. The present callback should display a native app sheet showing the authenticated account, verified recipient, action and exact document preview. Do not use model text as a confirmation UI.
4. Register only RequestShareReview(review: review) in the function builder for the scoped session. Keep the review ID inside the UI. On a deliberate button tap call review.decide(reviewID: request.id, approved: true) or pass false to decline. Invalidate the flow on dismissal, logout, cancellation, app backgrounding or changes to the selection or privileges. Use weak captures where the UI also owns the review.
5. Keep enqueue as a mock for evaluation. A production service must authenticate the user, enforce current access and consent, verify the exact revision and recipient, and prevent replay with a server-enforced single-use operation ID. The local 60-second deadline starts at creation. Recheck expiry before actual transmission. Never treat a client boolean or UUID as proof of authorization.

## Offline verification

Run from this folder with Swift 6 and a local checkout of the framework.

    bash verify.sh /absolute/path/to/SpeziLLM

Verified with Swift 6.0.3 on Linux against the [protocol at 8f1578f](https://github.com/StanfordSpezi/SpeziLLM/blob/8f1578f366e4916c7cf26187a9d1de37eb18d852/Sources/SpeziLLMOpenAI/FunctionCalling/LLMFunction.swift). The script compiles the upstream protocol alone into a temporary module. Each scenario makes 12 concurrent requests. The tests check one prompt at most, no implicit approval, changed identity or selection, revoked access, expiry, dismissal, incorrect review ID, denial, and one valid approval with a repeated callback.

This tests local policy behavior. Full Xcode, provider schema registration, UI behavior, backend authorization and model behavior remain unverified. The example cannot prevent sensitive input already included in an inference request from reaching the provider. Apply separate input minimization and diagnostic redaction policies.
