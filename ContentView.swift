import SwiftUI
import AVFoundation

struct ContentView: View {
@State private var st = 0
@State private var cl = 0
@State private var txt = ""
@State private var name = "TendiesWall"
@State private var busy = false
@State private var url: URL?
@State private var share = false

var body: some View {
    NavigationView {
        VStack {
            TimelineView(.animation) { t in
                let p = t.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.0) / 3.0
                Canvas { ctx, s in ctx.withCGContext { Self.draw($0, s, p, st, cl, txt) } }
            }.frame(height: 230).cornerRadius(16).padding(.horizontal)

            Form {
                Picker("Style", selection: $st) { Text("Orbs").tag(0); Text("Waves").tag(1); Text("Stars").tag(2) }.pickerStyle(.segmented)
                Picker("Color", selection: $cl) { Text("Purple").tag(0); Text("Orange").tag(1); Text("Blue").tag(2) }.pickerStyle(.segmented)
                TextField("Text", text: $txt)
                TextField("File name", text: $name)
                Button(busy ? "Rendering..." : "Create .tendies", action: build).disabled(busy)
                if url != nil { Button("Download .tendies") { share = true }.foregroundColor(.green) }
            }
        }.navigationTitle("Tendies Maker").sheet(isPresented: $share) { if let u = url { ShareSheet(items: [u]) } }
    }.navigationViewStyle(.stack)
}

static func draw(_ cg: CGContext, _ s: CGSize, _ p: Double, _ st: Int, _ cl: Int, _ txt: String) {
    let c1: UIColor = cl == 0 ? .systemPurple : (cl == 1 ? .systemOrange : .systemBlue)
    let c2: UIColor = cl == 0 ? .cyan : (cl == 1 ? .systemYellow : .systemGreen)
    cg.setFillColor(c1.withAlphaComponent(0.35).cgColor); cg.fill(CGRect(origin: .zero, size: s))
    let a = p * 2.0 * .pi
    for i in 0..<10 {
        let f = Double(i)
        cg.setFillColor((i % 2 == 0 ? c1 : c2).withAlphaComponent(0.75).cgColor)
        let x = st == 2 ? abs(sin(f * 19.1)) * s.width : s.width * (0.5 + 0.35 * sin(a + f))
        let y = st == 1 ? s.height * (0.2 + 0.06 * f) + sin(a + f) * 25 : s.height * (0.5 + 0.4 * cos(a + f))
        let r: CGFloat = st == 2 ? 8 : (st == 1 ? 18 : 65)
        cg.fillEllipse(in: CGRect(x: x - r / 2, y: y - r / 2, width: r, height: r))
    }
    if !txt.isEmpty {
        UIGraphicsPushContext(cg)
        (txt as NSString).draw(at: CGPoint(x: 30, y: s.height * 0.45), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 38), .foregroundColor: UIColor.white])
        UIGraphicsPopContext()
    }
}

func build() {
    busy = true
    let q = (st, cl, txt, name.isEmpty ? "Wall" : name)
    DispatchQueue.global().async {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let desc = dir.appendingPathComponent("Descriptors/\(UUID().uuidString)")
        try? fm.createDirectory(at: desc, withIntermediateDirectories: true)
        if let w = try? AVAssetWriter(outputURL: desc.appendingPathComponent("wallpaper.mov"), fileType: .mov) {
            let inp = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 720, AVVideoHeightKey: 1280])
            let adp = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: inp, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB, kCVPixelBufferWidthKey as String: 720, kCVPixelBufferHeightKey as String: 1280])
            w.add(inp); w.startWriting(); w.startSession(atSourceTime: .zero)
            for f in 0..<60 {
                while !inp.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.01) }
                var pb: CVPixelBuffer?
                if let pool = adp.pixelBufferPool { CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb) }
                if let b = pb {
                    CVPixelBufferLockBaseAddress(b, [])

if let cg = CGContext(data: CVPixelBufferGetBaseAddress(b), width: 720, height: 1280, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(b), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) {
                        cg.translateBy(x: 0, y: 1280); cg.scaleBy(x: 1, y: -1)
                        Self.draw(cg, CGSize(width: 720, height: 1280), Double(f) / 60.0, q.0, q.1, q.2)
                    }
                    CVPixelBufferUnlockBaseAddress(b, [])
                    adp.append(b, withPresentationTime: CMTime(value: Int64(f), timescale: 30))
                }
            }
            inp.markAsFinished(); let sem = DispatchSemaphore(value: 0); w.finishWriting { sem.signal() }; sem.wait()
        }
        let plist = try? PropertyListSerialization.data(fromPropertyList: ["PosterTitle": q.3, "IsLooping": true], format: .xml, options: 0)
        try? plist?.write(to: desc.appendingPathComponent("Info.plist"))
        let out = fm.temporaryDirectory.appendingPathComponent("\(q.3).tendies")
        try? fm.removeItem(at: out)
        NSFileCoordinator().coordinate(readingItemAt: dir, options: .forUploading, error: nil) { try? fm.moveItem(at: $0, to: out) }
        DispatchQueue.main.async { url = out; busy = false; share = true }
    }
}
}

struct ShareSheet: UIViewControllerRepresentable {
let items: [Any]
func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
