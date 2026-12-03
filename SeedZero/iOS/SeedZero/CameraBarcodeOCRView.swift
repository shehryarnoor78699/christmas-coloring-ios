import AVFoundation
import SwiftUI
import UIKit
import Vision

struct CameraBarcodeOCRView: UIViewControllerRepresentable {
    let ocrMode: Bool
    let torchOn: Bool
    let snapshotTrigger: Int
    let onBarcode: (String) -> Void
    let onOcrText: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerVC {
        let vc = ScannerVC()
        vc.onBarcode = onBarcode
        vc.onOcrText = onOcrText
        return vc
    }

    func updateUIViewController(_ uiViewController: ScannerVC, context: Context) {
        uiViewController.ocrMode = ocrMode
        uiViewController.setTorch(torchOn)
        if uiViewController.lastSnapshotTrigger != snapshotTrigger {
            uiViewController.lastSnapshotTrigger = snapshotTrigger
            if snapshotTrigger > 0 {
                uiViewController.captureLabelOCR()
            }
        }
    }

    final class ScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate, AVCapturePhotoCaptureDelegate {
        var ocrMode = false
        var lastSnapshotTrigger = 0
        var onBarcode: ((String) -> Void)?
        var onOcrText: ((String) -> Void)?

        private let session = AVCaptureSession()
        private let photoOutput = AVCapturePhotoOutput()
        private var previewLayer: AVCaptureVideoPreviewLayer?
        private var lastCodeTime: Date = .distantPast

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = UIColor(red: 0.04, green: 0.12, blue: 0.08, alpha: 1.0)
            configureCamera()
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            previewLayer?.frame = view.bounds
        }

        private func configureCamera() {
            guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized ||
                  AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined else { return }
            AVCaptureDevice.requestAccess(for: .video) { granted in
                guard granted else { return }
                DispatchQueue.main.async { self.setupSession() }
            }
        }

        private func setupSession() {
            guard session.inputs.isEmpty,
                  let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device) else { return }
            session.beginConfiguration()
            if session.canAddInput(input) { session.addInput(input) }

            let meta = AVCaptureMetadataOutput()
            if session.canAddOutput(meta) {
                session.addOutput(meta)
                meta.setMetadataObjectsDelegate(self, queue: .main)
                let wanted: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce, .code128, .qr]
                meta.metadataObjectTypes = wanted.filter { meta.availableMetadataObjectTypes.contains($0) }
            }
            if session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
            }
            session.commitConfiguration()

            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds
            view.layer.insertSublayer(layer, at: 0)
            previewLayer = layer

            DispatchQueue.global(qos: .userInitiated).async {
                self.session.startRunning()
            }
        }

        func setTorch(_ on: Bool) {
            guard let dev = AVCaptureDevice.default(for: .video), dev.hasTorch else { return }
            try? dev.lockForConfiguration()
            dev.torchMode = on ? .on : .off
            dev.unlockForConfiguration()
        }

        func captureLabelOCR() {
            guard session.isRunning else { return }
            let settings = AVCapturePhotoSettings()
            photoOutput.capturePhoto(with: settings, delegate: self)
        }

        func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
            guard !ocrMode,
                  Date().timeIntervalSince(lastCodeTime) > 2.2,
                  let readable = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  let val = readable.stringValue else { return }
            lastCodeTime = Date()
            onBarcode?(val)
        }

        func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
            guard let data = photo.fileDataRepresentation(),
                  let cgImage = UIImage(data: data)?.cgImage else { return }
            let req = VNRecognizeTextRequest { [weak self] request, _ in
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                let recognized = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
                if !recognized.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    DispatchQueue.main.async { self?.onOcrText?(recognized) }
                }
            }
            req.recognitionLevel = .accurate
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([req])
        }
    }
}
