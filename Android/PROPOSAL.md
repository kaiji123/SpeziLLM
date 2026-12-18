# Proposal for Stanford Spezi maintainers
## Add a Kotlin inference API and an offline Android example to SpeziKt

**Draft for discussion · 18 December 2026 · Community prototype**

Would the SpeziKt maintainers welcome a small Kotlin module for SpeziLLM sessions and an offline example in the existing sample app? If work has already started, where can contributors coordinate on the API and tests?

### Why this matters

An Apple-only study app can exclude otherwise eligible participants who own Android phones. Supporting the same basic conversation and cancellation behavior on both platforms would let research teams test workflows on participants’ own devices. An offline example also gives sites with limited connectivity a way to evaluate the interface before choosing a model or a data processor.

### Existing work

- In [SpeziLLM issue #67](https://github.com/StanfordSpezi/SpeziLLM/issues/67#issuecomment-2408158493), Vishnu Ravi directed Android contributors to SpeziKt on 11 October 2024.
- [SpeziKt](https://github.com/StanfordSpezi/SpeziKt) already provides Kotlin modules for the core, storage, accounts, health, UI and testing, plus an Android sample app. Its [Gradle module list](https://github.com/StanfordSpezi/SpeziKt/blob/main/settings.gradle.kts) did not list an LLM module at review time.
- [SpeziKt PR #212](https://github.com/StanfordSpezi/SpeziKt/pull/212) explores developer tools for creating Kotlin packages. It does not announce a provider runtime or release date for SpeziLLM.
- The public open and closed issue and PR searches in Spezi, SpeziLLM and SpeziKt did not establish a delivery schedule for an Android inference module. Any internal plans remain unknown.

### First contribution

The accompanying pilot adapts [the Swift mock implementation](https://github.com/StanfordSpezi/SpeziLLM/tree/8f1578f366e4916c7cf26187a9d1de37eb18d852/Sources/SpeziLLM/Mock) into a JVM library and a small Android consumer. A reviewer can send a sample message, stop a partial reply, clear the session and start again without a credential. The reply is always scripted. The standalone app makes the behavior reviewable before deciding on integration.

For an upstream contribution, move the agreed API into a SpeziKt module, adopt its build conventions and expose the example through its Compose sample app. Consider Flow for streaming and structured cancellation. Keep the mock provider available to tests and previews.

### Acceptance criteria for a first upstream PR

1. The mock emits the same four text fragments as Swift in the same order. Completed replies enter session history only when configured.
2. Stop prevents further fragments in that turn. Clear removes session and screen history. Delayed callbacks cannot write into a new turn.
3. Separate sessions keep independent histories. Tests require no network, credentials, model downloads or patient data.
4. Instrumented tests verify launch, send, stop, clear, rotation, keyboard layout and screen-reader controls on Android 12 and a current release. This device validation remains outstanding.
5. Document the local-only behavior and prevent the app from presenting a scripted response as clinical advice.

### Later work and decisions

Agree on where the API belongs and the session ownership rules before porting the queue and runner. Next, compare one provider against Swift using mocked streaming, errors and cancellation. Require an explicit destination choice, minimal data collection, credential protection, redacted diagnostics and independent user approval for consequential tool actions before enabling real transfers.

Treat local model runtimes, downloads, Fog and realtime audio as separate milestones. Evaluate model licenses, device memory, battery use, integrity verification and accessibility on devices representative of participating sites. Reuse existing SpeziKt components and leave the Apple package intact.
