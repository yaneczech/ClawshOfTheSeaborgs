// Raw frames from standard input and a wav become one mp4: encode <out.mp4> <sound.wav> <width> <height> <fps> [bits per second]
import AVFoundation
let a = CommandLine.arguments
let out = URL(fileURLWithPath: a[1]), sound = AVURLAsset(url: URL(fileURLWithPath: a[2]))
let w = Int(a[3])!, h = Int(a[4])!, fps = Int32(a[5])!
try? FileManager.default.removeItem(at: out)
let rate = a.count > 6 ? Int(a[6])! : 16_000_000
let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
    AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
    AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: rate, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: 120]])
let frames = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h])
let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 256_000])
for one in [video, audio] { one.expectsMediaDataInRealTime = false; writer.add(one) }
let reader = try AVAssetReader(asset: sound)
let track = AVAssetReaderTrackOutput(track: sound.tracks(withMediaType: .audio)[0], outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
reader.add(track); reader.startReading()
writer.startWriting(); writer.startSession(atSourceTime: .zero)
let both = DispatchGroup()
both.enter()
audio.requestMediaDataWhenReady(on: DispatchQueue(label: "sound")) {
    while audio.isReadyForMoreMediaData {
        guard let piece = track.copyNextSampleBuffer() else { audio.markAsFinished(); both.leave(); return }
        audio.append(piece)
    }
}
var n: Int64 = 0
let size = w * h * 4
while true {
    let data = FileHandle.standardInput.readData(ofLength: size)
    if data.count < size { break }
    autoreleasepool {
        while !video.isReadyForMoreMediaData { usleep(2000) }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, frames.pixelBufferPool!, &buffer)
        CVPixelBufferLockBaseAddress(buffer!, [])
        let base = CVPixelBufferGetBaseAddress(buffer!)!, row = CVPixelBufferGetBytesPerRow(buffer!)
        data.withUnsafeBytes { from in for y in 0..<h { memcpy(base + y * row, from.baseAddress! + y * w * 4, w * 4) } }
        CVPixelBufferUnlockBaseAddress(buffer!, [])
        frames.append(buffer!, withPresentationTime: CMTime(value: n, timescale: fps))
    }
    n += 1
}
video.markAsFinished(); both.wait()
let end = DispatchSemaphore(value: 0)
writer.finishWriting { end.signal() }
end.wait()
print(writer.status == .completed ? "OK \(n) frames" : "FAILED \(String(describing: writer.error))")
exit(writer.status == .completed ? 0 : 1)
