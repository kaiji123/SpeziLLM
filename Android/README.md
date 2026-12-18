# SpeziLLM Android pilot

Community Kotlin prototype for Android 12 or later. See the [maintainer proposal](PROPOSAL.md) for the rationale and next steps.

## Try the demo

Open this directory in Android Studio with JDK 17, Android SDK 35 and Build Tools 35.0.0. Choose the app configuration and an API 31+ device. From this folder the equivalent commands are

```sh
./gradlew :llm:test :app:assembleDebug
./gradlew :app:installDebug
```

The first Gradle build downloads dependencies. Open **SpeziLLM Pilot**, enter a fictional message and tap **Send**. The response streams “Mock Message from SpeziLLM!” regardless of input. Try **Stop** mid-reply, then **Clear**. Closing or recreating the activity resets the chat. The prototype uses no model or remote service. Use sample text only.

## Implementation status

| Swift area | Kotlin pilot | Next step |
| --- | --- | --- |
| LLMSchema, LLMSession, LLMPlatform | Platform factory, state, role-tagged context and cancellable callbacks | Provider errors and coroutine streams |
| LLMMockPlatform and LLMMockSession | Offline token sequence, optional context injection, fake scheduler tests | Shared platform queue and cross-platform fixtures |
| LLMRunner and LLMInferenceQueue | One turn per session | Multi-session scheduling and lifecycle ownership |
| SwiftUI test app | Standalone Android Views activity | SpeziKt Compose sample and device tests |
| OpenAI, Anthropic, Gemini, realtime, local models, downloads, Fog and function calling | Pending | Separate provider and permission reviews |

The library runs on a single owner thread. A new turn supersedes old callbacks after cancellation. History is capped at 40 messages and input at 1,024 UTF-16 units. The UI may show a stopped partial reply while session context includes only completed assistant messages. No API keys, analytics or storage are configured. The manifest requests no permissions. The window blocks screenshots to discourage accidental sharing.

## Verification

Eight JUnit tests passed using Kotlin 2.0.20 on a Java 21 runtime. The test APK was compiled directly with the Kotlin compiler, Android API 35, AAPT2 and D8, aligned and signed with a disposable test key. Android apksigner verified the signature. The Gradle project and Android device behavior still need verification. The standalone build does not modify SwiftPM or require SpeziKt.

## Attribution

Adapted from [Stanford SpeziLLM](https://github.com/StanfordSpezi/SpeziLLM/tree/8f1578f366e4916c7cf26187a9d1de37eb18d852) under the MIT license. See LICENSE.md. Gradle wrapper components are distributed under the Apache License 2.0.
