import AVFoundation
import Observation
import UIKit

/// Live in-app camera: AVCaptureSession + AVCapturePhotoOutput.
/// All session work runs on a private serial queue; observable state is updated on the main actor.
@Observable
final class CameraController: NSObject {
    enum Status: Equatable { case idle, ready, denied, unavailable }

    private(set) var status: Status = .idle
    private(set) var position: AVCaptureDevice.Position = .back
    private(set) var canFlip = false

    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let output = AVCapturePhotoOutput()
    @ObservationIgnored private let queue = DispatchQueue(label: "FriendshipStickers.camera")
    @ObservationIgnored private var input: AVCaptureDeviceInput?
    @ObservationIgnored private var configured = false
    /// Pending capture callbacks, keyed by the photo settings' unique id. Only touched on `queue`.
    @ObservationIgnored private var pending: [Int64: (UIImage?) -> Void] = [:]

    static var hasCamera: Bool {
        AVCaptureDevice.default(for: .video) != nil
    }

    // MARK: Lifecycle

    /// Asks for permission if needed, configures once, starts running.
    @MainActor
    func start() async {
        guard Self.hasCamera else { status = .unavailable; return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else { status = .denied; return }
        default:
            status = .denied
            return
        }
        let ok: Bool = await withCheckedContinuation { cont in
            queue.async {
                if !self.configured { self.configure() }
                if self.configured, !self.session.isRunning { self.session.startRunning() }
                cont.resume(returning: self.configured)
            }
        }
        status = ok ? .ready : .unavailable
        canFlip = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) != nil
            && AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
    }

    func stop() {
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    /// Runs on `queue`.
    private func configure() {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard let device = Self.device(for: position),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input), session.canAddOutput(output) else { return }
        session.addInput(input)
        session.addOutput(output)
        output.maxPhotoQualityPrioritization = .speed
        self.input = input
        configured = true
    }

    private static func device(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
            ?? AVCaptureDevice.default(for: .video)
    }

    // MARK: Flip

    @MainActor
    func flip() {
        let next: AVCaptureDevice.Position = position == .back ? .front : .back
        position = next
        queue.async {
            guard self.configured, let device = Self.device(for: next),
                  let newInput = try? AVCaptureDeviceInput(device: device) else { return }
            self.session.beginConfiguration()
            if let old = self.input { self.session.removeInput(old) }
            if self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
                self.input = newInput
            } else if let old = self.input {
                self.session.addInput(old)
            }
            self.session.commitConfiguration()
        }
    }

    // MARK: Capture

    /// Takes a photo. Upright, mirrored for the front camera (matches the preview), max 2048px.
    func capture() async -> UIImage? {
        await withCheckedContinuation { cont in
            queue.async {
                guard self.configured, self.session.isRunning else { cont.resume(returning: nil); return }
                if let connection = self.output.connection(with: .video) {
                    if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
                    if connection.isVideoMirroringSupported {
                        connection.automaticallyAdjustsVideoMirroring = false
                        connection.isVideoMirrored = self.position == .front
                    }
                }
                let settings = AVCapturePhotoSettings()
                settings.photoQualityPrioritization = .speed
                self.pending[settings.uniqueID] = { image in cont.resume(returning: image) }
                self.output.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    /// Redraws upright (bakes EXIF orientation) and downsizes for the pipeline.
    private static func normalize(_ image: UIImage, maxSide: CGFloat = 2048) -> UIImage {
        let size = image.size
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        let id = photo.resolvedSettings.uniqueID
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:)).map { Self.normalize($0) }
        queue.async {
            self.pending.removeValue(forKey: id)?(image)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: Error?) {
        // Safety net: if no photo was delivered, resume the waiter with nil.
        let id = resolvedSettings.uniqueID
        queue.async {
            self.pending.removeValue(forKey: id)?(nil)
        }
    }
}
