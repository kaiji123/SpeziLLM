// SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
// SPDX-License-Identifier: MIT

import SpeziLLM
import Testing


@Suite("Streaming assistant text")
@MainActor
struct AssistantStreamingTests {
    @Test("Every fragment is visible immediately, even across Unicode boundaries")
    func visiblePrefixes() throws {
        var context: LLMContext = []
        context.append(userInput: "Start")
        context.append(assistantOutput: "")
        let initial = try #require(context.last)
        var expected = ""
        for piece in ["Cafe", "\u{301}", " 👩", "\u{200D}", "💻", "", "\n", "終"] {
            expected += piece
            context.append(assistantOutput: piece)
            let current = try #require(context.last)
            #expect(current.content.utf8.elementsEqual(expected.utf8))
            #expect(current.id == initial.id)
            #expect(current.date == initial.date)
            #expect(!current.complete)
            #expect(context.count == 2)
        }
        context.completeAssistantStreaming()
        #expect(context.last?.complete == true)
    }

    @Test("A saved context keeps its original text and completion state")
    func snapshotIsolation() throws {
        let prefix = String(repeating: "word ", count: 256)
        var context: LLMContext = []
        context.append(assistantOutput: prefix)
        let snapshot = context
        context.append(assistantOutput: "more", complete: true)
        #expect(snapshot.last?.content == prefix)
        #expect(snapshot.last?.complete == false)
        #expect(context.last?.content == prefix + "more")
        let previous = try #require(context.last)
        context.append(assistantOutput: "new", overwrite: true)
        let replacement = try #require(context.last)
        #expect(replacement.content == "new")
        #expect(!replacement.complete)
        #expect(replacement.id == previous.id)
        #expect(replacement.date == previous.date)
        #expect(previous.content == prefix + "more")
    }

    @Test("Appending text after a different role or tool call creates a new message")
    func messageBoundaries() {
        let tool = LLMContextEntity.ToolCall(id: "one", name: "lookup", arguments: "{}")
        let roles: [LLMContextEntity.Role] = [.system, .user, .assistant(toolCalls: [tool]), .tool(id: "one", name: "lookup")]
        for role in roles {
            let original = LLMContextEntity(role: role, content: "keep")
            var context = [original]
            context.append(assistantOutput: "reply", complete: true, overwrite: true)
            #expect(context.count == 2)
            #expect(context.first == original)
            #expect(context.last?.role == .assistant())
            #expect(context.last?.content == "reply")
            #expect(context.last?.complete == true)
        }
    }

    @Test("Long replies retain every fragment and stay in one message")
    func longReply() {
        let fragment = "Swift 🩺 "
        var context: LLMContext = []
        for _ in 0..<16_384 {
            context.append(assistantOutput: fragment)
        }
        context.completeAssistantStreaming()
        #expect(context.count == 1)
        #expect(context.first?.content == String(repeating: fragment, count: 16_384))
        #expect(context.first?.complete == true)
    }
}
