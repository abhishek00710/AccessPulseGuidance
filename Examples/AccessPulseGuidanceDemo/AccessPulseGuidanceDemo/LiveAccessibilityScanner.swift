import AVFoundation
import AccessPulseAccessibilityKit
import Combine
import Foundation
import Vision

final class LiveAccessibilityScanner: NSObject, ObservableObject {
    @Published private(set) var snapshot: SurroundingsSnapshot = .empty
    @Published private(set) var authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Published private(set) var isRunning = false
    @Published private(set) var isUsingDemoFeed = false

    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "com.accesspulse.scanner.session")
    private let outputQueue = DispatchQueue(label: "com.accesspulse.scanner.output", qos: .userInitiated)
    private let videoOutput = AVCaptureVideoDataOutput()
    private var isConfigured = false
    private var isProcessingFrame = false
    private var processedFrameCount = 0

    var statusLabel: String {
        switch snapshot.captureMode {
        case .liveCamera:
            return "Camera is reading nearby text and people in real time, while Vision image classification and scene cues add object context."
        case .demoPreview:
            return "Using a deterministic surroundings demo feed for repeatable testing."
        case .unavailable:
            switch authorizationStatus {
            case .denied, .restricted:
                return "Camera permission is unavailable, so surroundings guidance is paused."
            default:
                return "Open the live scan to detect nearby text, people, and scene cues."
            }
        }
    }

    func start(configuration: DemoLaunchConfiguration) {
        if configuration.usesDemoSurroundings {
            isUsingDemoFeed = true
            snapshot = SurroundingsAnalyzer.makeSnapshot(
                recognizedText: configuration.demoSceneText,
                detectedObjects: [],
                peopleCount: configuration.demoPeopleCount ?? 0,
                captureMode: .demoPreview
            )
            isRunning = false
            return
        }

        isUsingDemoFeed = false
        authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

        switch authorizationStatus {
        case .authorized:
            startLiveCapture()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.authorizationStatus = granted ? .authorized : .denied
                    if granted {
                        self.startLiveCapture()
                    } else {
                        self.snapshot = SurroundingsAnalyzer.makeSnapshot(
                            recognizedText: [],
                            detectedObjects: [],
                            peopleCount: 0,
                            captureMode: .unavailable
                        )
                    }
                }
            }
        case .denied, .restricted:
            snapshot = SurroundingsAnalyzer.makeSnapshot(
                recognizedText: [],
                detectedObjects: [],
                peopleCount: 0,
                captureMode: .unavailable
            )
            isRunning = false
        @unknown default:
            snapshot = SurroundingsAnalyzer.makeSnapshot(
                recognizedText: [],
                detectedObjects: [],
                peopleCount: 0,
                captureMode: .unavailable
            )
            isRunning = false
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
            DispatchQueue.main.async {
                self.isRunning = false
            }
        }
    }

    private func startLiveCapture() {
        sessionQueue.async {
            self.configureSessionIfNeeded()
            guard self.isConfigured else { return }
            if !self.session.isRunning {
                self.session.startRunning()
            }
            DispatchQueue.main.async {
                self.isRunning = self.session.isRunning
            }
        }
    }

    private func configureSessionIfNeeded() {
        guard !isConfigured else { return }

        session.beginConfiguration()
        session.sessionPreset = .high

        defer {
            session.commitConfiguration()
            isConfigured = session.inputs.isEmpty == false && session.outputs.isEmpty == false
        }

        guard
            let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
            let input = try? AVCaptureDeviceInput(device: camera),
            session.canAddInput(input)
        else {
            DispatchQueue.main.async {
                self.snapshot = SurroundingsAnalyzer.makeSnapshot(
                    recognizedText: [],
                    detectedObjects: [],
                    peopleCount: 0,
                    captureMode: .unavailable
                )
            }
            return
        }

        session.addInput(input)

        guard session.canAddOutput(videoOutput) else { return }
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: outputQueue)
        session.addOutput(videoOutput)
    }
}

extension LiveAccessibilityScanner: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        processedFrameCount += 1
        guard processedFrameCount.isMultiple(of: 15), !isProcessingFrame else { return }

        isProcessingFrame = true
        defer { isProcessingFrame = false }

        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = .accurate
        textRequest.usesLanguageCorrection = true

        let humanRequest = VNDetectHumanRectanglesRequest()
        let classifyRequest = VNClassifyImageRequest()
        classifyRequest.preferBackgroundProcessing = true

        do {
            let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .up, options: [:])
            try handler.perform([textRequest, humanRequest, classifyRequest])

            let textLines = (textRequest.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }

            let peopleCount = humanRequest.results?.count ?? 0
            let detectedObjects = (classifyRequest.results ?? [])
                .prefix(3)
                .map {
                    DetectedObject(
                        label: $0.identifier.replacingOccurrences(of: "_", with: " "),
                        confidence: Double($0.confidence),
                        source: .visionImageClassifier
                    )
                }

            let nextSnapshot = SurroundingsAnalyzer.makeSnapshot(
                recognizedText: Array(textLines.prefix(3)),
                detectedObjects: detectedObjects,
                peopleCount: peopleCount,
                captureMode: .liveCamera
            )

            DispatchQueue.main.async {
                self.snapshot = nextSnapshot
            }
        } catch {
            DispatchQueue.main.async {
                if !self.snapshot.hasContent {
                    self.snapshot = SurroundingsAnalyzer.makeSnapshot(
                        recognizedText: [],
                        detectedObjects: [],
                        peopleCount: 0,
                        captureMode: .unavailable
                    )
                }
            }
        }
    }
}
