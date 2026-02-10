import SwiftUI
import AVFoundation
import UIKit

struct CameraCaptureView: UIViewControllerRepresentable {
    @Binding var captureRequested: Bool
    var isActive: Bool
    var onImage: (UIImage) -> Void
    var onError: (String) -> Void

    func makeUIViewController(context: Context) -> CameraCaptureController {
        let controller = CameraCaptureController()
        controller.onImage = onImage
        controller.onError = onError
        return controller
    }

    func updateUIViewController(_ uiViewController: CameraCaptureController, context: Context) {
        uiViewController.setActive(isActive)

        if captureRequested {
            uiViewController.capturePhoto()
            DispatchQueue.main.async {
                captureRequested = false
            }
        }
    }
}

final class CameraCaptureController: UIViewController, AVCapturePhotoCaptureDelegate {
    var onImage: ((UIImage) -> Void)?
    var onError: ((String) -> Void)?

    private let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private let sessionQueue = DispatchQueue(label: "lifecapture.camera.session")
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var isConfigured = false
    private var configurationFailed = false
    private var didReportStartFailure = false
    private var isActive = true

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        if isActive {
            checkPermissionAndConfigure()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard isActive else { return }
        if !isConfigured {
            checkPermissionAndConfigure()
        } else {
            startSession()
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if isActive {
            startSession()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        stopSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
        if let connection = previewLayer?.connection, connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
    }

    func capturePhoto() {
        guard session.isRunning else { return }
        let settings = AVCapturePhotoSettings()
        settings.isHighResolutionPhotoEnabled = true
        output.capturePhoto(with: settings, delegate: self)
    }

    func setActive(_ active: Bool) {
        guard isActive != active else { return }
        isActive = active

        if active {
            if !isConfigured {
                checkPermissionAndConfigure()
            } else {
                startSession()
            }
        } else {
            stopSession()
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            onError?("Erreur photo: \(error.localizedDescription)")
            return
        }
        guard let data = photo.fileDataRepresentation(), let image = UIImage(data: data) else {
            onError?("Photo invalide.")
            return
        }
        onImage?(image)
    }

    private func checkPermissionAndConfigure() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    if granted {
                        if self.isActive {
                            self.configureSession()
                        }
                    } else {
                        self.onError?("Accès caméra refusé.")
                    }
                }
            }
        case .denied, .restricted:
            onError?("Accès caméra refusé.")
        @unknown default:
            onError?("Accès caméra indisponible.")
        }
    }

    private func configureSession() {
        guard !isConfigured else { return }
        guard !configurationFailed else { return }
        isConfigured = true
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
                ?? AVCaptureDevice.default(for: .video)
            guard let device, let input = try? AVCaptureDeviceInput(device: device) else {
                self.session.commitConfiguration()
                self.configurationFailed = true
                DispatchQueue.main.async {
                    self.onError?("Caméra indisponible.")
                }
                return
            }

            if self.session.inputs.isEmpty, self.session.canAddInput(input) {
                self.session.addInput(input)
            }

            if self.session.outputs.isEmpty, self.session.canAddOutput(self.output) {
                self.session.addOutput(self.output)
            }
            self.output.isHighResolutionCaptureEnabled = true

            self.session.commitConfiguration()

            DispatchQueue.main.async {
                if self.previewLayer == nil {
                    let preview = AVCaptureVideoPreviewLayer(session: self.session)
                    preview.videoGravity = .resizeAspectFill
                    preview.frame = self.view.bounds
                    self.view.layer.insertSublayer(preview, at: 0)
                    self.previewLayer = preview
                }
                if self.isActive {
                    self.startSession()
                }
            }
        }
    }

    private func startSession() {
        guard isActive else { return }
        guard !session.isRunning else { return }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.startRunning()
            if !self.session.isRunning, !self.didReportStartFailure {
                self.didReportStartFailure = true
                DispatchQueue.main.async {
                    self.onError?("Caméra indisponible.")
                }
            }
        }
    }

    private func stopSession() {
        guard session.isRunning else { return }
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
        }
    }
}
