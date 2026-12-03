package com.play.fsplayer_android.croe

import android.os.Handler
import android.os.Looper
import com.play.fsplayer_android.PigeonEventSink

class QueuingPigeonEventSink<T> {
    private var delegate: PigeonEventSink<T>? = null
    private val eventQueue = ArrayDeque<T>()
    private var done = false
    private val mainHandler = Handler(Looper.getMainLooper())

    fun setDelegate(sink: PigeonEventSink<T>?) {
        synchronized(eventQueue) {
            delegate = sink
        }
        maybeFlush()
    }

    fun success(event: T) {
        synchronized(eventQueue) {
            if (done) return
            // 防止高频流（如 PCM）在无监听者时无限积压导致 OOM
            if (delegate == null && eventQueue.size >= 50) {
                eventQueue.removeFirst()
            }
            eventQueue.addLast(event)
        }
        maybeFlush()
    }

    fun clearIf(predicate: (T) -> Boolean) {
        synchronized(eventQueue) {
            eventQueue.removeAll(predicate)
        }
    }

    fun endOfStream() {
        synchronized(eventQueue) {
            done = true
        }
        maybeFlush()
    }

    private fun maybeFlush() {
        // 确保 PigeonEventSink 永远在 Android 主线程调用，防止跨线程崩溃
        if (Looper.myLooper() != Looper.getMainLooper()) {
            mainHandler.post { maybeFlush() }
            return
        }

        synchronized(eventQueue) {
            val target = delegate ?: return
            while (eventQueue.isNotEmpty()) {
                target.success(eventQueue.removeFirst())
            }
            if (done) {
                target.endOfStream()
            }
        }
    }
}
