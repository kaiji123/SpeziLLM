// SPDX-License-Identifier: MIT
// Kotlin adaptation of SpeziLLM's LLMSession and LLMMockSession.
package demo.llm

enum class State { READY, LOADING, GENERATING, CLOSED }
enum class Role { USER, ASSISTANT }
data class Message(val role: Role, val text: String)
data class Schema(val injectIntoContext: Boolean = false)
interface Session : AutoCloseable {
    val state: State
    val context: List<Message>
    fun generate(prompt: String, onToken: (String) -> Unit, onComplete: () -> Unit)
    fun cancel()
    fun clear()
}

fun interface Platform { fun session(schema: Schema): Session }

// Schedule asynchronously on the same serial event loop as all Session methods.
// Return a function that removes the pending task.
fun interface Scheduler { fun after(milliseconds: Long, task: () -> Unit): () -> Unit }
class MockPlatform(private val scheduler: Scheduler) : Platform {
    override fun session(schema: Schema): Session = MockSession(schema, scheduler)
}

private class MockSession(private val schema: Schema, private val scheduler: Scheduler) : Session {
    private val owner = Thread.currentThread()
    private val history = ArrayDeque<Message>()
    private val tokens = listOf("Mock ", "Message ", "from ", "SpeziLLM!")
    private var pending: (() -> Unit)? = null
    private var generation = 0L
    override var state = State.READY
        private set
    override val context: List<Message> get() { checkThread(); return history.toList() }

    private fun checkThread() = check(Thread.currentThread() === owner)
    private fun remember(message: Message) {
        if (history.size == 40) history.removeFirst()
        history.addLast(message)
    }

    override fun generate(prompt: String, onToken: (String) -> Unit, onComplete: () -> Unit) {
        checkThread()
        check(state == State.READY)
        require(prompt.isNotBlank() && prompt.length <= 1024)
        val id = ++generation
        remember(Message(Role.USER, prompt))
        state = State.LOADING
        fun schedule(index: Int) {
            pending = scheduler.after(if (index == 0) 1000L else 500L) {
                checkThread()
                if (generation != id) return@after
                pending = null
                state = State.GENERATING
                try {
                    onToken(tokens[index])
                } catch (error: Throwable) {
                    if (id == generation) cancel()
                    throw error
                }
                if (generation != id) return@after
                if (index < tokens.lastIndex) {
                    schedule(index + 1)
                } else {
                    if (schema.injectIntoContext) remember(Message(Role.ASSISTANT, tokens.joinToString("")))
                    state = State.READY
                    onComplete()
                }
            }
        }
        schedule(0)
    }

    override fun cancel() {
        checkThread()
        if (state == State.CLOSED) return
        generation++
        pending?.invoke()
        pending = null
        state = State.READY
    }
    override fun clear() { cancel(); history.clear() }
    override fun close() { clear(); state = State.CLOSED }
}
