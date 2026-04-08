import AccessPulseAccessibilityKit
import Combine
import SwiftUI
import UIKit
import Vision

@MainActor
final class VisualScreenAnalyzer: ObservableObject {
    @Published private(set) var latestSnapshot: UIUnderstandingSnapshot?
    @Published private(set) var latestImage: UIImage?
    @Published private(set) var latestRecognizedText: [RecognizedTextRegion] = []
    @Published private(set) var latestControlRegions: [VisualControlRegion] = []
    @Published private(set) var statusLabel = "Capture the visible screen to infer structure from screenshot text and layout cues."
    @Published private(set) var isAnalyzing = false

    func analyzeCurrentWindow() async {
        isAnalyzing = true
        defer { isAnalyzing = false }

        guard let image = captureCurrentWindowImage() else {
            statusLabel = "Could not capture the current screen."
            latestSnapshot = nil
            latestRecognizedText = []
            latestControlRegions = []
            latestImage = nil
            return
        }

        latestImage = image

        do {
            let artifact = try await buildArtifact(from: image)
            latestRecognizedText = artifact.recognizedTextRegions
            latestControlRegions = artifact.controlRegions
            latestSnapshot = VisualUIUnderstandingEngine.analyze(artifact: artifact)
            statusLabel = "Visual analysis completed from a live screenshot using OCR plus detected control regions."
        } catch {
            latestSnapshot = nil
            latestRecognizedText = []
            latestControlRegions = []
            statusLabel = "Visual analysis failed while reading screenshot text."
        }
    }

    private func buildArtifact(from image: UIImage) async throws -> UIScreenArtifact {
        guard let cgImage = image.cgImage else {
            throw VisualAnalysisError.missingCGImage
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        let rectangleRequest = VNDetectRectanglesRequest()
        rectangleRequest.maximumObservations = 24
        rectangleRequest.minimumAspectRatio = 0.2
        rectangleRequest.maximumAspectRatio = 1.0
        rectangleRequest.minimumSize = 0.04
        rectangleRequest.minimumConfidence = 0.45
        rectangleRequest.quadratureTolerance = 18
        rectangleRequest.preferBackgroundProcessing = true

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: image.cgImageOrientation, options: [:])
        try handler.perform([request, rectangleRequest])

        let observations = request.results ?? []
        let recognizedText = observations.compactMap { observation -> RecognizedTextRegion? in
            guard let candidate = observation.topCandidates(1).first else {
                return nil
            }

            let rect = observation.boundingBox
            return RecognizedTextRegion(
                text: candidate.string,
                confidence: Double(candidate.confidence),
                frame: NormalizedRect(
                    minX: Double(rect.minX),
                    minY: Double(1 - rect.maxY),
                    width: Double(rect.width),
                    height: Double(rect.height)
                )
            )
        }

        let controlRegions = (rectangleRequest.results ?? []).compactMap { observation -> VisualControlRegion? in
            let rect = observation.boundingBox
            let normalized = NormalizedRect(
                minX: Double(rect.minX),
                minY: Double(1 - rect.maxY),
                width: Double(rect.width),
                height: Double(rect.height)
            )

            guard normalized.width > 0.12, normalized.height > 0.025 else {
                return nil
            }

            let overlappingTexts = recognizedText.filter { normalized.intersects($0.frame) || normalized.contains($0.frame) }
            let inferredKind: VisualControlKind

            if normalized.width > 0.32 && normalized.height < 0.09 {
                inferredKind = normalized.minY > 0.68 ? .buttonCandidate : .inputCandidate
            } else if normalized.height > 0.1 {
                inferredKind = .cardCandidate
            } else if overlappingTexts.contains(where: { text in
                let lower = text.text.lowercased()
                return lower.contains("review") || lower.contains("submit") || lower.contains("continue") || lower.contains("confirm")
            }) {
                inferredKind = .buttonCandidate
            } else {
                inferredKind = .inputCandidate
            }

            return VisualControlRegion(
                frame: normalized,
                confidence: Double(observation.confidence),
                kind: inferredKind
            )
        }

        return UIScreenArtifact(
            canvasSize: UIScreenCanvasSize(
                width: Double(image.size.width),
                height: Double(image.size.height)
            ),
            recognizedTextRegions: recognizedText,
            controlRegions: deduplicate(controlRegions)
        )
    }

    private func captureCurrentWindowImage() -> UIImage? {
        guard
            let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
            let window = scene.windows.first(where: \.isKeyWindow)
        else {
            return nil
        }

        let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
        return renderer.image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
    }

    private func deduplicate(_ regions: [VisualControlRegion]) -> [VisualControlRegion] {
        var filtered: [VisualControlRegion] = []

        for region in regions.sorted(by: { $0.confidence > $1.confidence }) {
            if filtered.contains(where: { existing in
                existing.kind == region.kind &&
                existing.frame.intersects(region.frame) &&
                abs(existing.frame.width - region.frame.width) < 0.05 &&
                abs(existing.frame.height - region.frame.height) < 0.05
            }) {
                continue
            }
            filtered.append(region)
        }

        return Array(filtered.prefix(10))
    }
}

private enum VisualAnalysisError: Error {
    case missingCGImage
}

private extension UIImage {
    var cgImageOrientation: CGImagePropertyOrientation {
        switch imageOrientation {
        case .up: return .up
        case .down: return .down
        case .left: return .left
        case .right: return .right
        case .upMirrored: return .upMirrored
        case .downMirrored: return .downMirrored
        case .leftMirrored: return .leftMirrored
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}
