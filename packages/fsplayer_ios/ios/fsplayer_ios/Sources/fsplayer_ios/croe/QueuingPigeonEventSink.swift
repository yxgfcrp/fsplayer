import Flutter
import Foundation

final class QueuingPigeonEventSink<T> {
    private var delegate: PigeonEventSink<T>?
    private var eventQueue: [T] = []
    private var done = false
    private let lock = NSLock()

    func setDelegate(_ sink: PigeonEventSink<T>?) {
        lock.lock()
        delegate = sink
        lock.unlock()
        maybeFlush()
    }

    func success(_ event: T) {
        lock.lock()
        if done {
            lock.unlock()
            return
        }
        if delegate == nil && eventQueue.count >= 50 {
            eventQueue.removeFirst()
        }
        eventQueue.append(event)
        lock.unlock()
        maybeFlush()
    }

    func clearIf(_ predicate: (T) -> Bool) {
        lock.lock()
        eventQueue.removeAll(where: predicate)
        lock.unlock()
    }

    func endOfStream() {
        lock.lock()
        done = true
        lock.unlock()
        maybeFlush()
    }

    private func maybeFlush() {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in
                self?.maybeFlush()
            }
            return
        }

        lock.lock()
        guard let target = delegate else {
            lock.unlock()
            return
        }
        let pending = eventQueue
        eventQueue.removeAll()
        let isDone = done
        lock.unlock()

        for event in pending {
            target.success(event)
        }
        if isDone {
            target.endOfStream()
        }
    }
}
