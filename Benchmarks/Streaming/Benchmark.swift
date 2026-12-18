// SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
// SPDX-License-Identifier: MIT

import Foundation


extension LLMContext {
    // Frozen behavior of 8f1578f for plain append. Keep independent of the implementation under test.
    @MainActor
    fileprivate mutating func referenceAppend(_ output: String, complete: Bool = false, overwrite: Bool = false) {
        guard let previous = last, case .assistant(let calls) = previous.role, calls.isEmpty else {
            append(.init(role: .assistant(), content: output, complete: complete))
            return
        }
        self[count - 1] = .init(
            role: .assistant(),
            content: overwrite ? output : previous.content + output,
            complete: complete,
            id: previous.id,
            date: previous.date
        )
    }
}


@MainActor
@main
struct StreamingBenchmark {
    @inline(never)
    static func consume(_ fragments: [String], reference: Bool, retainPrevious: Bool) -> LLMContext {
        var context: LLMContext = []
        for fragment in fragments {
            let previous = retainPrevious ? context.last : nil
            if reference {
                context.referenceAppend(fragment)
            } else {
                context.append(assistantOutput: fragment)
            }
            withExtendedLifetime(previous) {}
        }
        context.completeAssistantStreaming()
        return context
    }

    static func main() {
        print("scenario,fragments,bytes,trial,implementation,elapsed_ns")
        run(retainPrevious: false)
        run(retainPrevious: true)
    }

    static func run(retainPrevious: Bool) {
        let scenario = retainPrevious ? "retained" : "unique"
        let words = ["data", " set", " and", " row"]
        for size in [512, 4096, 16_384] {
            let fragments = (0..<size).map { words[$0 % words.count] }
            let expected = fragments.joined()
            for trial in 0...31 {
                for reference in trial.isMultiple(of: 2) ? [true, false] : [false, true] {
                    let start = DispatchTime.now().uptimeNanoseconds
                    let result = consume(fragments, reference: reference, retainPrevious: retainPrevious)
                    let elapsed = DispatchTime.now().uptimeNanoseconds - start
                    precondition(result.count == 1 && result[0].role == .assistant() && result[0].complete)
                    precondition(result[0].content.utf8.elementsEqual(expected.utf8))
                    if trial > 0 {
                        let label = reference ? "reference" : "candidate"
                        print("\(scenario),\(size),\(expected.utf8.count),\(trial),\(label),\(elapsed)")
                    }
                }
            }
        }
    }
}
