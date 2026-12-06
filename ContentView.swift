let x = abs(sin(f * 19.1)) * s.width
            let y = (abs(cos(f * 43.7)) + p).truncatingRemainder(dividingBy: 1.0) * s.height
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.fillEllipse(in: CGRect(x: x, y: y, width: 6, height: 6))
        }
    }
    if !txt.isEmpty {
        UIGraphicsPushContext(ctx)
        (txt as NSString).draw(
            at: CGPoint(x: 40, y: s.height * 0.5),
            withAttributes: [.font: UIFont.boldSystemFont(ofSize: 42), .foregroundColor: UIColor.white]
        )
        UIGraphicsPopContext()
    }
}

func build() {
    busy = true
    let curStyle = style
    let curPalette = Self.palettes[palette]
    let curText = text
    let curName = name.isEmpty ? "Wall" : name
    
    DispatchQueue.global(qos: .userInitiated).async {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let desc = dir.appendingPathComponent("Descriptors/\(UUID().uuidString)")
        try? fm.createDirectory(at: desc, withIntermediateDirectories: true)
        let mov = desc.appendingPathComponent("wallpaper.mov")
        
        if let w = try? AVAssetWriter(outputURL: mov, fileType: .mov) {
            let settings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: 720,
                AVVideoHeightKey: 1280
            ]
            let inp = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
            let attrs: [String: Any] = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
                kCVPixelBufferWidthKey as String: 720,
                kCVPixelBufferHeightKey as String: 1280
            ]
            let adp = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: inp, sourcePixelBufferAttributes: attrs)
            w.add(inp)
            w.startWriting()
            w.startSession(atSourceTime: .zero)
            
            for f in 0..<60 {
                while !inp.isReadyForMoreMediaData {
                    Thread.sleep(forTimeInterval: 0.01)
                }
                var pb: CVPixelBuffer?
                if let pool = adp.pixelBufferPool {
                    CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb)
                }
                if let b = pb {
                    CVPixelBufferLockBaseAddress(b, [])
                    if let ctx = CGContext(
                        data: CVPixelBufferGetBaseAddress(b),
                        width: 720,
                        height: 1280,
                        bitsPerComponent: 8,
                        bytesPerRow: CVPixelBufferGetBytesPerRow(b),
                        space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
                    ) {
                        ctx.translateBy(x: 0, y: 1280)
                        ctx.scaleBy(x: 1, y: -1)
                        Self.draw(ctx, CGSize(width: 720, height: 1280), Double(f) / 60.0, curStyle, curPalette, curText)
                    }
                    CVPixelBufferUnlockBaseAddress(b, [])
                    adp.append(b, withPresentationTime: CMTime(value: Int64(f), timescale: 30))
                }
            }
            inp.markAsFinished()
            let sem = DispatchSemaphore(value: 0)
            w.finishWriting { sem.signal() }
            sem.wait()
        }
        
        let dict: [String: Any] = ["PosterTitle": curName, "IsLooping": true]
        let plist = try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
        try? plist?.write(to: desc.appendingPathComponent("Info.plist"))
        
        let out = fm.temporaryDirectory.appendingPathComponent("\(curName).tendies")
        try? fm.removeItem(at: out)
        NSFileCoordinator().coordinate(readingItemAt: dir, options: .forUploading, error: nil) { z in
            try? fm.moveItem(at: z, to: out)
        }
        DispatchQueue.main.async {
            fileURL = out

busy = false
            share = true
        }
    }
}
}

struct ShareView: UIViewControllerRepresentable {
let items: [Any]
func makeUIViewController(context: Context) -> UIActivityViewController {
UIActivityViewController(activityItems: items, applicationActivities: nil)
}
func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
