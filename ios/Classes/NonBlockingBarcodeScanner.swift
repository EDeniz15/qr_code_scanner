//
//  NonBlockingBarcodeScanner.swift
//  flutter_qr
//

import AVFoundation
import Foundation
import MTBBarcodeScanner

/// `MTBBarcodeScanner.stopScanning` detaches the preview layer from the
/// capture session on the main thread while the session is still running.
/// AVFoundation then rebuilds the capture graph synchronously, so the main
/// thread waits for the camera for several seconds. With Flutter's merged
/// UI and platform threads, Dart waits too and the whole app freezes when the
/// scanner screen closes.
///
/// This scanner stops the session first, on the scanner's own serial queue
/// (after any pending start), and only then runs the original
/// `stopScanning` on the main thread, where detaching a stopped session is
/// cheap.
final class NonBlockingBarcodeScanner: MTBBarcodeScanner {
    private static let sessionQueueKey = "privateSessionQueue"
    private static let sessionKey = "session"

    private var isStopping = false

    override func stopScanning() {
        guard !isStopping,
              let queue = privateValue(NonBlockingBarcodeScanner.sessionQueueKey) as? DispatchQueue,
              let session = privateValue(NonBlockingBarcodeScanner.sessionKey) as? AVCaptureSession else {
            super.stopScanning()
            return
        }

        isStopping = true
        queue.async {
            session.stopRunning()
            DispatchQueue.main.async {
                self.isStopping = false
                self.stopScanningNow()
            }
        }
    }

    private func stopScanningNow() {
        super.stopScanning()
    }

    /// Reads a private property of `MTBBarcodeScanner`, or nil when it does
    /// not exist, so a different version of the pod falls back to the
    /// original `stopScanning` instead of crashing.
    private func privateValue(_ key: String) -> Any? {
        guard responds(to: NSSelectorFromString(key)) else { return nil }
        return value(forKey: key)
    }
}
