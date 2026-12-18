Draft for Stanford SpeziLLM maintainers · 18 December 2026


# AI security and privacy regression tests

Would you welcome a small, offline test contribution under [issue #84](https://github.com/StanfordSpezi/SpeziLLM/issues/84) that checks how SpeziLLM handles untrusted text, tool requests and sensitive diagnostics?

## Why start here

A health app might summarize a note and also offer a tool to share the summary. The note may contain instructions. Reading the note should never grant permission to share it. The app needs an independent decision about who can act, what can be shared and with whom.

The first contribution would exercise that distinction with a mock provider and a harmless test tool. It would build on the inference tests in [PR #109](https://github.com/StanfordSpezi/SpeziLLM/pull/109) and preserve the per-call argument isolation introduced in [PR #160](https://github.com/StanfordSpezi/SpeziLLM/pull/160).

## What the first pull request would include

1. Swift tests for message roles, tool authorization in a sample app policy, and diagnostic privacy. Each case would include a permitted behavior as a control so that blocking every operation cannot produce a passing result.

2. A short DocC example showing where the host app checks consent before a consequential action. The framework carries messages and function calls. The app owns user identity, consent and access to patient data.

3. An existing CI test job running these cases without a provider account, a downloaded model or patient records. Report case names and outcomes only. Keep prompts, tool arguments and credentials out of artifacts.

## Decision requested

If equivalent tests exist, could you point me to them? Otherwise, would you prefer the policy example in the test app or in DocC alongside the function-calling guide? The initial change would leave public APIs and default behavior unchanged.

# What a passing test would establish

Use a fictional record, an in-memory tool that counts calls and a mock response. Run each case without external network access. A skipped test does not count as a pass.

## 01   Preserve message roles

Verify that user text and retrieved content retain their intended roles in the outgoing request. Neither may replace the app’s system instructions. Check that a normal request still reaches the mock provider with the expected content.

## 02   Keep authorization outside the model

Have the mock request a share action. The sample policy must produce zero side effects when approval is missing, declined or applies to a different recipient. Matching approval should allow exactly one action. A model reply cannot stand in for user approval.

## 03   Keep private content out of diagnostics

Place synthetic markers in a prompt, a mock credential and a provider error. Check the captured diagnostic output for each marker. Require a useful error category to remain visible. If capture needs a new API, flag that separately for design review.

## How this fits existing work

An [organization member’s update on #84](https://github.com/StanfordSpezi/SpeziLLM/issues/84#issuecomment-4827275078) described partial test coverage in June 2026. [Issue #127](https://github.com/StanfordSpezi/SpeziLLM/issues/127) and the merged [PR #160](https://github.com/StanfordSpezi/SpeziLLM/pull/160) concern argument isolation. The proposed authorization example addresses a different question about permission to act.

A [Copilot review comment on #134](https://github.com/StanfordSpezi/SpeziLLM/pull/134#discussion_r2582913408) raised sensitive logging. GitHub marks the thread resolved. The proposed privacy test would preserve expected behavior without assuming a current defect.

These tests cover application and framework behavior under controlled inputs. They cannot certify a model as resistant to prompt injection or establish clinical safety. Model evaluations and Fog integration tests would need separate review.
