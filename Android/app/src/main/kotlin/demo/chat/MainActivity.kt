// SPDX-License-Identifier: MIT
package demo.chat

import android.app.Activity
import android.graphics.Color
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.InputFilter
import android.view.View
import android.view.WindowManager
import android.widget.*
import demo.llm.*

class MainActivity : Activity() {
    private val handler = Handler(Looper.getMainLooper())
    private val session = MockPlatform(Scheduler { delay, task ->
        val runnable = Runnable { task() }
        handler.postDelayed(runnable, delay)
        return@Scheduler { handler.removeCallbacks(runnable) }
    }).session(Schema(injectIntoContext = true))

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        val pad = (18 * resources.displayMetrics.density).toInt()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.rgb(244, 248, 249))
            setPadding(pad, pad, pad, pad)
            setOnApplyWindowInsetsListener { _, insets ->
                val edges = insets.getInsets(android.view.WindowInsets.Type.systemBars() or
                    android.view.WindowInsets.Type.displayCutout())
                setPadding(pad + edges.left, pad + edges.top, pad + edges.right, pad + edges.bottom)
                insets
            }
        }
        fun label(id: Int, size: Float) = TextView(this).apply {
            setText(id)
            textSize = size
            setTextColor(Color.rgb(15, 63, 72))
            setPadding(0, pad / 3, 0, pad / 3)
        }
        root.addView(label(R.string.app_name, 26f))
        root.addView(label(R.string.notice, 15f))
        val actions = LinearLayout(this)
        val status = label(R.string.ready, 15f)
        status.accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        actions.addView(status, LinearLayout.LayoutParams(0, -2, 1f))
        val clear = Button(this).apply { setText(R.string.clear) }
        actions.addView(clear)
        root.addView(actions)
        val messages = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val scroll = ScrollView(this).apply { addView(messages) }
        root.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        val composer = LinearLayout(this)
        val input = EditText(this).apply {
            setHint(R.string.hint)
            maxLines = 3
            filters = arrayOf(InputFilter.LengthFilter(1024))
            isSaveEnabled = false
            importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_NO
        }
        val send = Button(this).apply { setText(R.string.send) }
        composer.addView(input, LinearLayout.LayoutParams(0, -2, 1f))
        composer.addView(send)
        root.addView(composer)
        fun bubble(user: Boolean, body: String): TextView {
            if (messages.childCount >= 40) messages.removeViewAt(0)
            val text = TextView(this).apply {
                textSize = 17f
                text = body
                setTextColor(if (user) Color.WHITE else Color.rgb(18, 47, 62))
                background = android.graphics.drawable.GradientDrawable().apply {
                    cornerRadius = pad.toFloat()
                    setColor(if (user) Color.rgb(0, 100, 95) else Color.WHITE)
                }
                setPadding(pad, pad / 2, pad, pad / 2)
            }
            messages.addView(text, LinearLayout.LayoutParams(-2, -2).apply {
                gravity = if (user) android.view.Gravity.END else android.view.Gravity.START
                bottomMargin = pad / 2
            })
            scroll.post { scroll.fullScroll(View.FOCUS_DOWN) }
            return text
        }
        fun resetButtons(message: Int) {
            status.setText(message)
            send.setText(R.string.send)
        }
        fun clearChat() {
            session.clear()
            messages.removeAllViews()
            input.text.clear()
            resetButtons(R.string.ready)
            bubble(false, getString(R.string.example))
        }
        clear.setOnClickListener { clearChat() }
        send.setOnClickListener {
            if (session.state != State.READY) {
                session.cancel()
                resetButtons(R.string.stopped)
                return@setOnClickListener
            }
            val prompt = input.text.toString().trim()
            if (prompt.isBlank()) return@setOnClickListener
            input.text.clear()
            bubble(true, prompt)
            status.setText(R.string.streaming)
            send.setText(R.string.stop)
            var reply: TextView? = null
            session.generate(prompt, { token ->
                val target = reply ?: bubble(false, "").also { reply = it }
                target.append(token)
            }, { resetButtons(R.string.ready) })
        }
        clearChat()
        setContentView(root)
    }

    override fun onDestroy() {
        session.close()
        super.onDestroy()
    }
}
