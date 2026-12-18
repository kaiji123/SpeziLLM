package demo.llm

import org.junit.Assert.*
import org.junit.Test

class SessionTest {
    private val queue = ArrayDeque<() -> Unit>()
    private val platform = MockPlatform(Scheduler { _, task ->
        queue.addLast(task)
        return@Scheduler { queue.remove(task) }
    })
    private val session = platform.session(Schema(true))
    private var result = ""
    private var completed = 0
    private fun start(s: Session = session) = s.generate("Hello", { result += it }, { completed++ })
    private fun drain() { while (queue.isNotEmpty()) queue.removeFirst()() }

    @Test fun streamAndCommit() {
        start()
        assertEquals(State.LOADING, session.state)
        queue.removeFirst()()
        assertEquals(State.GENERATING, session.state)
        drain()
        assertEquals("Mock Message from SpeziLLM!", result)
        assertEquals(Message(Role.ASSISTANT, result), session.context.last())
        assertEquals(1, completed)
        assertEquals(State.READY, session.state)
    }
    @Test fun cancelMidstream() {
        start()
        queue.removeFirst()()
        session.cancel()
        drain()
        assertEquals("Mock ", result)
        assertEquals(0, completed)
        assertEquals(1, session.context.size)
    }
    @Test fun staleCallbackCannotReachNextTurn() {
        start()
        val delayed = queue.removeFirst()
        session.clear()
        start()
        delayed()
        drain()
        assertEquals(1, completed)
        assertEquals(2, session.context.size)
    }
    @Test fun noOverlappingTurns() {
        start()
        assertThrows(IllegalStateException::class.java) { start() }
    }
    @Test fun isolatedContextAndOptOut() {
        val other = platform.session(Schema())
        start(other)
        drain()
        assertEquals(1, other.context.size)
        assertTrue(session.context.isEmpty())
    }
    @Test fun closeIsFinal() {
        start()
        session.close()
        assertTrue(queue.isEmpty())
        assertTrue(session.context.isEmpty())
        assertThrows(IllegalStateException::class.java) { start() }
    }
    @Test fun inputAndHistoryBounds() {
        for (value in listOf(" ", "x".repeat(1025))) {
            assertThrows(IllegalArgumentException::class.java) { session.generate(value, {}, {}) }
        }
        repeat(25) { start(); drain() }
        assertEquals(40, session.context.size)
    }
    @Test fun cancelInCallback() {
        session.generate("Hello", { session.cancel() }, { fail() })
        drain()
        assertEquals(State.READY, session.state)
        assertEquals(1, session.context.size)
    }
}
