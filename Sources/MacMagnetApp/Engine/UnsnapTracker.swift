import CoreGraphics
import Foundation
import MacMagnetCore

@MainActor
final class UnsnapTracker {
    struct PreSnapRecord {
        let originalSize: CGSize
        let snappedFrameAX: CGRect
    }

    private var records: [WindowIdentity: PreSnapRecord] = [:]

    func recordSnap(for identity: WindowIdentity, originalSize: CGSize, snappedFrameAX: CGRect) {
        records[identity] = PreSnapRecord(originalSize: originalSize, snappedFrameAX: snappedFrameAX)
    }

    /// Consumes the stored pre-snap size when a tracked window starts being dragged.
    /// Returns `nil` if the window was not tracked or was manually resized after snapping.
    func consumeIfEligible(for identity: WindowIdentity, currentSize: CGSize) -> CGSize? {
        guard let record = records.removeValue(forKey: identity) else {
            return nil
        }

        guard UnsnapMath.sizesMatch(currentSize, record.snappedFrameAX.size) else {
            return nil
        }

        return record.originalSize
    }

    func clear(for identity: WindowIdentity) {
        records.removeValue(forKey: identity)
    }

    func clearAll() {
        records.removeAll()
    }
}
