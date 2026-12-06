let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let desc = dir.appendingPathComponent("Descriptors/\(UUID().uuidString)")
        try? fm.createDirectory(at: desc, withIntermediateDirectories: true)
        let mov = desc.appendingPathComponent("wallpaper.mov")
        
        if let w = try? AVAssetWriter(outputURL: mov, fileType: .mov) {
            let inp = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 720, AVVideoHeightKey: 1280])
            let adp = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: inp, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB, kCVPixelBufferWidthKey as String: 720, kCVPixelBufferHeightKey as String: 1280])
            w.add(inp); w.startWriting(); w.startSession(atSourceTime: .zero)
            for f in 0..<60 {
                while !inp.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.01) }
                var pb: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, adp.pixelBufferPool!, &pb)
                if let b = pb {
                    CVPixelBufferLockBaseAddress(b, [])
                    if let ctx = CGContext(data: CVPixelBufferGetBaseAddress(b), width: 720, height: 1280, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(b), space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) {
                        ctx.translateBy(x: 0, y: 1280); ctx.scaleBy(x: 1, y: -1)
                        Self.draw(ctx, CGSize(width: 720, height: 1280), Double(f)/60.0, cur.0, palettes[cur.1], cur.3)
                    }
                    CVPixelBufferUnlockBaseAddress(b, [])
                    adp.append(b, withPresentationTime: CMTime(value: Int64(f), timescale: 30))
                }
            }
            inp.markAsFinished()
            let sem = DispatchSemaphore(value: 0)
            w.finishWriting { sem.signal() }; sem.wait()
        }
        
        let plist = try? PropertyListSerialization.data(fromPropertyList: ["PosterTitle": cur.4, "IsLooping": true], format: .xml, options: 0)
        try? plist?.write(to: desc.appendingPathComponent("Info.plist"))
        let out = fm.temporaryDirectory.appendingPathComponent("\(cur.4).tendies")
        try? fm.removeItem(at: out)
        NSFileCoordinator().coordinate(readingItemAt: dir, options: .forUploading, error: nil) { z in
            try? fm.moveItem(at: z, to: out)
        }
        DispatchQueue.main.async { fileURL = out; busy = false; share = true }
    }
}
}

struct ShareView: UIViewControllerRepresentable {
let items: [Any]
func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
