import SwiftUI
import AVFoundation
import Vision
import UIKit

// MARK: - Tap result overlay annotation
struct ScanAnnotation: Identifiable {
    let id = UUID()
    let position: CGPoint
    let label: String
    let riskColor: Color
    var analysisText: String?
    var isLoading: Bool
}

// MARK: - Camera Session Manager
final class CameraSessionManager: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    let photoOutput = AVCapturePhotoOutput()

    @Published var isRunning = false
    @Published var permissionDenied = false
    @Published var noCamera = false

    private var captureCompletion: ((UIImage?) -> Void)?
    private var isConfigured = false

    func start() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted { self?.configureAndStart() }
                    else { self?.permissionDenied = true }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    func configureAndStart() {
        // If already configured just start the session
        if isConfigured {
            if !session.isRunning {
                DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                    self?.session.startRunning()
                    DispatchQueue.main.async { self?.isRunning = true }
                }
            }
            return
        }

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                DispatchQueue.main.async { self.noCamera = true }
                return
            }
            self.session.addInput(input)

            if self.session.canAddOutput(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
            }
            self.session.commitConfiguration()
            self.isConfigured = true

            self.session.startRunning()
            DispatchQueue.main.async { self.isRunning = true }
        }
    }

    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        guard session.isRunning else { completion(nil); return }
        captureCompletion = completion
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        let cb = captureCompletion
        captureCompletion = nil
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            cb?(nil); return
        }
        cb?(image)
    }
}

// MARK: - Camera Preview via UIViewControllerRepresentable
// Using a UIViewController gives us viewDidAppear/viewDidLayoutSubviews
// so the preview layer always has a real frame before the session starts.
struct CameraPreviewController: UIViewControllerRepresentable {
    let session: AVCaptureSession

    func makeUIViewController(context: Context) -> CameraVC {
        let vc = CameraVC()
        vc.session = session
        return vc
    }

    func updateUIViewController(_ uiViewController: CameraVC, context: Context) {}

    final class CameraVC: UIViewController {
        var session: AVCaptureSession?
        private var previewLayer: AVCaptureVideoPreviewLayer?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            // Set up preview layer here · view has a real frame at this point
            guard previewLayer == nil, let session else { return }
            let layer = AVCaptureVideoPreviewLayer(session: session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = view.bounds
            view.layer.insertSublayer(layer, at: 0)
            previewLayer = layer
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            previewLayer?.frame = view.bounds
        }
    }
}

// MARK: - LiveFloodScannerView
struct LiveFloodScannerView: View {
    @StateObject private var camera = CameraSessionManager()
    @StateObject private var engine = AIRecoveryEngine.shared

    @State private var annotations: [ScanAnnotation] = []
    @State private var pendingCapture = false
    @State private var showResultSheet = false
    @State private var resultAnnotation: ScanAnnotation?

    var onImageCaptured: ((UIImage) -> Void)?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if camera.permissionDenied {
                    permissionDeniedView
                } else if camera.noCamera {
                    noCameraView
                } else {
                    // Camera feed fills entire screen
                    CameraPreviewController(session: camera.session)
                        .ignoresSafeArea()

                    // Tap gesture layer
                    Color.clear
                        .contentShape(Rectangle())
                        .ignoresSafeArea()
                        .onTapGesture { location in
                            handleTap(at: location)
                        }

                    // Annotations
                    ForEach(annotations) { ann in
                        annotationBubble(ann)
                            .position(ann.position)
                    }

                    // Chrome · safe-area insets via GeometryReader
                    VStack(spacing: 0) {
                        // Top instruction, pushed below notch/Dynamic Island
                        Spacer().frame(height: 64)

                        HStack(spacing: 8) {
                            Image(systemName: "hand.tap.fill")
                                .font(.system(.subheadline, design: .serif))
                            Text("Tap any object to scan flood risk")
                                .font(.system(.subheadline, design: .serif))
                                .fontWeight(.medium)
                        }
                        .foregroundColor(AppPalette.paper)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))

                        Spacer()

                        // Bottom clear button
                        HStack {
                            Spacer()
                            if !annotations.isEmpty {
                                Button(action: { annotations.removeAll() }) {
                                    Label("Clear \(annotations.count) scan\(annotations.count == 1 ? "" : "s")",
                                          systemImage: "xmark.circle")
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundColor(AppPalette.paper)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Color.black.opacity(0.5))
                                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                                }
                                .padding(.trailing, 16)
                            }
                        }
                        Spacer().frame(height: geo.safeAreaInsets.bottom + 20)
                    }
                }
            }
        }
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
        .sheet(isPresented: $showResultSheet) {
            if let ann = resultAnnotation {
                scanResultSheet(ann)
            }
        }
    }

    // MARK: - No Camera (Simulator)

    private var noCameraView: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.slash.fill")
                .font(.system(size: 56))
                .foregroundColor(AppPalette.ink)
            Text("Camera Not Available")
                .font(.system(.title3, design: .serif)).fontWeight(.semibold)
            Text("The live scanner requires a physical iPhone. The iOS Simulator has no camera hardware.")
                .font(.system(.subheadline, design: .serif)).foregroundColor(AppPalette.ink)
                .multilineTextAlignment(.center).padding(.horizontal)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppPalette.paper)
    }

    // MARK: - Permission Denied

    private var permissionDeniedView: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.slash.fill")
                .font(.system(size: 56))
                .foregroundColor(AppPalette.ink)
            Text("Camera Access Required")
                .font(.system(.title3, design: .serif)).fontWeight(.semibold)
            Text("Enable camera access in Settings to use the live flood scanner.")
                .font(.system(.subheadline, design: .serif)).foregroundColor(AppPalette.ink)
                .multilineTextAlignment(.center).padding(.horizontal)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppPalette.paper)
    }

    // MARK: - Annotation Bubble

    @ViewBuilder
    private func annotationBubble(_ ann: ScanAnnotation) -> some View {
        VStack(spacing: 4) {
            if ann.isLoading {
                HStack(spacing: 6) {
                    ProgressView().scaleEffect(0.65).tint(.white)
                    Text("Scanning...")
                        .font(.system(.caption2, design: .monospaced)).fontWeight(.semibold).foregroundColor(AppPalette.paper)
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.blue.opacity(0.85))
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
            } else {
                Button(action: {
                    resultAnnotation = ann
                    showResultSheet = true
                }) {
                    HStack(spacing: 5) {
                        Circle().fill(ann.riskColor).frame(width: 8, height: 8)
                        Text(ann.label)
                            .font(.system(.caption2, design: .monospaced)).fontWeight(.bold).foregroundColor(AppPalette.paper).lineLimit(1)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.black.opacity(0.7))
                    .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(ann.riskColor, lineWidth: 1.5))
                }
                Rectangle().fill(ann.riskColor).frame(width: 2, height: 14)
                Circle().fill(ann.riskColor).frame(width: 6, height: 6)
            }
        }
    }

    // MARK: - Result Sheet

    private func scanResultSheet(_ ann: ScanAnnotation) -> some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(ann.riskColor)
                            .frame(width: 48, height: 48)
                            .overlay(
                                Image(systemName: riskIcon(ann.riskColor))
                                    .foregroundColor(AppPalette.paper).font(.system(.title3, design: .serif))
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ann.label).font(.system(.title3, design: .serif)).fontWeight(.bold)
                            Text("AI flood risk assessment").font(.system(.caption, design: .monospaced)).foregroundColor(AppPalette.ink)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppPalette.paper)
                    .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))

                    if let analysis = ann.analysisText, !analysis.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("AI Analysis", systemImage: "brain").font(.system(.headline, design: .serif))
                            Text(analysis)
                                .font(.system(.subheadline, design: .serif)).foregroundColor(AppPalette.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(16)
                        .background(AppPalette.paper)
                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                    }

                    Button(action: { showResultSheet = false }) {
                        Text("Continue Scanning")
                            .font(.system(.headline, design: .serif)).foregroundColor(AppPalette.paper)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(Color.blue.gradient).cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                    }
                }
                .padding(16)
            }
            .background(AppPalette.paper)
            .navigationTitle("Scan Result")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showResultSheet = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func riskIcon(_ color: Color) -> String {
        color == .red ? "exclamationmark.triangle.fill" :
        color == .orange ? "cloud.rain.fill" : "checkmark.shield.fill"
    }

    // MARK: - Tap Handling

    private func handleTap(at location: CGPoint) {
        guard !pendingCapture else { return }
        pendingCapture = true

        let loadingAnn = ScanAnnotation(
            position: location, label: "Scanning...",
            riskColor: .blue, analysisText: nil, isLoading: true
        )
        annotations.append(loadingAnn)

        camera.capturePhoto { image in
            guard let image else {
                DispatchQueue.main.async {
                    self.removeAnnotation(id: loadingAnn.id)
                    self.pendingCapture = false
                }
                return
            }
            self.onImageCaptured?(image)
            let cropped = self.cropAroundTap(location: location, in: image) ?? image
            self.classifyAndDescribe(image: cropped) { label, riskColor, analysisText in
                DispatchQueue.main.async {
                    self.removeAnnotation(id: loadingAnn.id)
                    let result = ScanAnnotation(
                        position: location, label: label,
                        riskColor: riskColor, analysisText: analysisText, isLoading: false
                    )
                    self.annotations.append(result)
                    self.resultAnnotation = result
                    self.showResultSheet = true
                    self.pendingCapture = false
                }
            }
        }
    }

    private func removeAnnotation(id: UUID) {
        annotations.removeAll { $0.id == id }
    }

    // MARK: - Vision + GPT Classification

    private func classifyAndDescribe(image: UIImage,
                                     completion: @escaping (String, Color, String?) -> Void) {
        guard let cgImage = image.cgImage else {
            completion("Object", .gray, nil); return
        }
        let request = VNClassifyImageRequest { req, _ in
            let topLabel: String
            if let results = req.results as? [VNClassificationObservation], let top = results.first {
                topLabel = top.identifier.replacingOccurrences(of: "_", with: " ").capitalized
            } else {
                topLabel = "Object"
            }
            self.engine.analyzeFloodDamageImage(image) { analysisText in
                let risk = self.riskLevel(from: analysisText ?? "")
                let color: Color = risk == "high" ? .red : risk == "medium" ? .orange : .green
                completion(self.shortLabel(topLabel: topLabel, risk: risk), color, analysisText)
            }
        }
        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        }
    }

    private func riskLevel(from text: String) -> String {
        let t = text.lowercased()
        if t.contains("high risk") || t.contains("severe") || t.contains("critical") ||
           t.contains("immediate danger") || t.contains("unsafe") { return "high" }
        if t.contains("moderate") || t.contains("medium risk") || t.contains("caution") { return "medium" }
        return "low"
    }

    private func shortLabel(topLabel: String, risk: String) -> String {
        let prefix = risk == "high" ? "⚠️ High" : risk == "medium" ? "⚡ Moderate" : "✓ Safe"
        let trimmed = topLabel.count > 12 ? String(topLabel.prefix(12)) + "…" : topLabel
        return "\(prefix): \(trimmed)"
    }

    // MARK: - Crop around tap point

    private func cropAroundTap(location: CGPoint, in image: UIImage) -> UIImage? {
        let screen = UIScreen.main.bounds.size
        let img = image.size
        let cropW = img.width * 0.35
        let cropH = img.height * 0.35
        let rect = CGRect(
            x: max(0, location.x * (img.width / screen.width) - cropW / 2),
            y: max(0, location.y * (img.height / screen.height) - cropH / 2),
            width: min(cropW, img.width),
            height: min(cropH, img.height)
        )
        guard let cg = image.cgImage?.cropping(to: rect) else { return nil }
        return UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
    }
}

// MARK: - AIRecoveryEngine vision convenience
extension AIRecoveryEngine {
    func analyzeFloodDamageImage(_ image: UIImage, completion: @escaping (String?) -> Void) {
        OpenAIService().analyzeFloodDamageImage(
            image,
            context: "Live room scan during a flood event. Identify visible flood damage, structural risk, or safety hazards. Be specific and concise (3-4 sentences).",
            completion: completion
        )
    }
}
