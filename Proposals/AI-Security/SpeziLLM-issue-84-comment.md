Would a small set of offline security and privacy regression tests fit the scope of this issue? I’d like to build on the mocked inference work in #109 and the per-call argument isolation in #160.

The first contribution would cover three behaviors.

- User and retrieved text stay separate from app-defined system instructions when a request is assembled.
- A sample app policy allows a mock sharing tool to act only with approval for that specific action and recipient. The test checks both allowed and denied cases.
- Diagnostic output keeps a useful error category without exposing synthetic prompt or credential markers.

The tests would use synthetic data and a mock provider, with no API key or live inference. They would check behavior the app and framework can enforce. Evaluating a model’s resistance to prompt injection would be a separate effort.

Is any of this already covered or in progress? If the scope fits, would you prefer the authorization example in the test app or in the DocC function-calling guide?
