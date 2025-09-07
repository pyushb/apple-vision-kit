//
//  ContentView.swift
//  vision_eye
//
//  Created by Piyush BHaradwaj on 07/09/25.
//

import SwiftUI
import VisionKit
import Vision

struct ContentView: View {
    var body: some View {
        TabView {
            DocumentScannerDemoView()
                .tabItem {
                    Label("Document Scanner", systemImage: "doc.text.viewfinder")
                }

            ImageAnalyzerDemoView()
                .tabItem {
                    Label("Image Analyzer", systemImage: "text.magnifyingglass")
                }
            
            // The new tab for the Live Data Scanner, only shown on iOS 16+
            if #available(iOS 16.0, *) {
                DataScannerDemoView()
                    .tabItem {
                        Label("Live Scanner", systemImage: "barcode.viewfinder")
                    }
            }
        }
    }
}

// MARK: - Document Scanner Demo

struct DocumentScannerDemoView: View {
    @State private var showScanner = false
    @State private var scannedImages: [UIImage] = []

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if scannedImages.isEmpty {
                    Text("Tap the button below to start scanning a document using the built-in VisionKit UI.")
                        .multilineTextAlignment(.center)
                        .padding()
                } else {
                    Text("Scanned Documents (\(scannedImages.count))")
                        .font(.headline)
                    
                    ScrollView(.horizontal, showsIndicators: true) {
                        HStack {
                            ForEach(scannedImages, id: \.self) { image in
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 200)
                                    .cornerRadius(8)
                                    .shadow(radius: 5)
                                    .padding(.horizontal, 5)
                            }
                        }
                        .padding()
                    }
                }

                Spacer()

                Button(action: {
                    self.scannedImages = [] // Clear previous scans
                    self.showScanner = true
                }) {
                    Label("Scan Document", systemImage: "camera")
                        .font(.title2)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.bottom)
            }
            .navigationTitle("Document Scanner")
            .sheet(isPresented: $showScanner) {
                DocumentScanner(scannedImages: $scannedImages)
            }
        }
    }
}

// A UIViewControllerRepresentable to wrap the VNDocumentCameraViewController
struct DocumentScanner: UIViewControllerRepresentable {
    @Binding var scannedImages: [UIImage]
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let documentViewController = VNDocumentCameraViewController()
        documentViewController.delegate = context.coordinator
        return documentViewController
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        var parent: DocumentScanner

        init(_ parent: DocumentScanner) {
            self.parent = parent
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            parent.scannedImages.removeAll()
            for pageNumber in 0..<scan.pageCount {
                let image = scan.imageOfPage(at: pageNumber)
                parent.scannedImages.append(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            print("Document scanner failed with error: \(error.localizedDescription)")
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}


// MARK: - Image Analyzer (Live Text) Demo

// This new view will be presented as a sheet to show the interactive analysis.
struct AnalysisDetailView: View {
    let image: UIImage
    let analysis: ImageAnalysis
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        NavigationView {
            AnalyzableImageView(uiImage: image, analysis: analysis)
                // .ignoresSafeArea() // This was causing the zoom issue.
                .navigationTitle("Interactive Text")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            presentationMode.wrappedValue.dismiss()
                        }
                    }
                }
        }
    }
}

struct ImageAnalyzerDemoView: View {
    // State variables for the image picker
    @State private var capturedImage: UIImage?
    @State private var showImagePicker = false
    @State private var showActionSheet = false
    @State private var sourceType: UIImagePickerController.SourceType = .camera
    
    // New state for analysis results
    @State private var analysis: ImageAnalysis?
    @State private var showAnalysisSheet = false
    @State private var isAnalyzing = false

    var body: some View {
        NavigationView {
            VStack(spacing: 15) {
                // The new view that replaces the old layout
                if let image = capturedImage {
                    ZStack(alignment: .bottom) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                        
                        // Analysis Button
                        Button(action: {
                            showAnalysisSheet = true
                        }) {
                            Label("View Analysis", systemImage: "text.magnifyingglass")
                                .fontWeight(.semibold)
                                .padding()
                                .background(.thinMaterial)
                                .foregroundColor(.primary)
                                .cornerRadius(12)
                        }
                        .padding()
                        .disabled(analysis == nil) // Disabled until analysis is complete
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 5)
                    .padding()
                    
                    if isAnalyzing {
                        ProgressView("Analyzing Image...")
                            .padding()
                    }

                } else {
                    // Placeholder view
                    VStack {
                        Spacer()
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        Text("Select an image to get started.")
                            .font(.title3)
                            .foregroundColor(.secondary)
                            .padding(.top)
                        Spacer()
                    }
                }
                
                Spacer()
                
                // Choose Image Source Button remains at the bottom
                Button(action: {
                    self.showActionSheet = true
                }) {
                    Label("Choose Image Source", systemImage: "photo.on.rectangle.angled")
                        .font(.title2)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding()
            }
            .navigationTitle("Text and Data Detection") // Renamed title
            .actionSheet(isPresented: $showActionSheet) {
                ActionSheet(title: Text("Select Image Source"), buttons: [
                    .default(Text("Camera")) {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            self.sourceType = .camera
                            self.showImagePicker = true
                        } else {
                            print("Camera not available on this device.")
                        }
                    },
                    .default(Text("Photo Library")) {
                        self.sourceType = .photoLibrary
                        self.showImagePicker = true
                    },
                    .cancel()
                ])
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(selectedImage: $capturedImage, sourceType: self.sourceType)
            }
            .sheet(isPresented: $showAnalysisSheet) {
                // Present the new detail view
                if let img = capturedImage, let an = analysis {
                    AnalysisDetailView(image: img, analysis: an)
                }
            }
            .onChange(of: capturedImage) { newImage in
                // Trigger analysis when a new image is selected
                guard let imageToAnalyze = newImage else {
                    analysis = nil
                    return
                }
                analyzeImage(imageToAnalyze)
            }
        }
    }
    
    // Function to perform the analysis
    private func analyzeImage(_ image: UIImage) {
        isAnalyzing = true
        analysis = nil
        
        let analyzer = ImageAnalyzer()
        let configuration = ImageAnalyzer.Configuration([.text])
        
        Task {
            do {
                let analysisResult = try await analyzer.analyze(image, configuration: configuration)
                DispatchQueue.main.async {
                    self.analysis = analysisResult
                    self.isAnalyzing = false
                }
            } catch {
                print("Image analysis failed: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.isAnalyzing = false
                }
            }
        }
    }
}

// A UIViewRepresentable to wrap a UIImageView with ImageAnalysisInteraction
// Now it takes the analysis as an input instead of performing it.
struct AnalyzableImageView: UIViewRepresentable {
    var uiImage: UIImage
    var analysis: ImageAnalysis

    func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.image = uiImage
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
        imageView.isUserInteractionEnabled = true
        
        addInteraction(to: imageView, with: analysis)
        
        return imageView
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        // If the image or analysis changes, re-configure the interaction.
        if uiView.image != uiImage {
            uiView.image = uiImage
        }
        addInteraction(to: uiView, with: analysis)
    }

    private func addInteraction(to imageView: UIImageView, with newAnalysis: ImageAnalysis) {
        // Clear existing interactions to avoid duplicates
        imageView.interactions.removeAll()
        
        let interaction = ImageAnalysisInteraction()
        imageView.addInteraction(interaction)
        
        interaction.analysis = newAnalysis
        interaction.preferredInteractionTypes = .automatic
    }
}


// A UIViewControllerRepresentable to wrap the UIImagePickerController
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    let sourceType: UIImagePickerController.SourceType
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let imagePicker = UIImagePickerController()
        imagePicker.sourceType = self.sourceType
        imagePicker.delegate = context.coordinator
        return imagePicker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - Live Data Scanner (DataScannerViewController) Demo
@available(iOS 16.0, *)
struct DataScannerDemoView: View {
    @State private var showLiveScanner = false
    @State private var scannedItems: [String] = []

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if DataScannerViewController.isSupported {
                    if !scannedItems.isEmpty {
                        List(scannedItems, id: \.self) { item in
                            Text(item)
                        }
                    } else {
                        Text("Tap the button below to start scanning live text and QR codes from the camera.")
                            .multilineTextAlignment(.center)
                            .padding()
                    }

                    Spacer()

                    Button(action: {
                        self.scannedItems = []
                        self.showLiveScanner = true
                    }) {
                        Label("Start Live Scan", systemImage: "barcode.viewfinder")
                            .font(.title2)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .padding(.bottom)

                } else {
                    Text("Live Data Scanner is not supported on this device.")
                        .font(.headline)
                        .padding()
                }
            }
            .navigationTitle("Live Scanner")
            .sheet(isPresented: $showLiveScanner) {
                DataScannerView(scannedItems: $scannedItems)
            }
        }
    }
}

@available(iOS 16.0, *)
struct DataScannerView: UIViewControllerRepresentable {
    @Binding var scannedItems: [String]
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let dataScanner = DataScannerViewController(
            recognizedDataTypes: [.text(), .barcode()],
            qualityLevel: .balanced,
            recognizesMultipleItems: true,
            isHighlightingEnabled: true
        )
        dataScanner.delegate = context.coordinator
        return dataScanner
    }

    func updateUIViewController(_ uiViewController: DataScannerViewController, context: Context) {
        // Start scanning when the view appears
        try? uiViewController.startScanning()
    }
    
    static func dismantleUIViewController(_ uiViewController: DataScannerViewController, coordinator: Coordinator) {
        // Stop scanning when the view is dismissed
        uiViewController.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var parent: DataScannerView

        init(_ parent: DataScannerView) {
            self.parent = parent
        }
        
        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            switch item {
            case .text(let text):
                parent.scannedItems.append(text.transcript)
            case .barcode(let barcode):
                if let urlString = barcode.payloadStringValue {
                    parent.scannedItems.append(urlString)
                }
            @unknown default:
                print("Tapped on an unknown item type.")
            }
            // You could optionally dismiss the scanner after a successful tap
            // parent.presentationMode.wrappedValue.dismiss()
        }
        
        func dataScannerDidBecomeUnavailable(_ dataScanner: DataScannerViewController, withError error: DataScannerViewController.ScanningUnavailable) {
            print("Data scanner became unavailable with error: \(error.localizedDescription)")
        }
    }
}

