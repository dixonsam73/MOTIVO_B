//
//  VideoOutsideCopy.swift
//  MOTIVO
//
//  C-75 step 6, C-320: THE COPY OF A VIDEO THAT LEAVES FOR ANOTHER APP
//  (Share Outside Études). Full length, with no Études limit on size.
//
//  The Journal keeps the original, untouched. What leaves never carries
//  location, device, lens or date details, and never carries picture or
//  sound from outside what the file plays. The original is never the
//  fallback.
//
//  THE PICTURE, and the file decides which:
//
//    1. NOTHING IS HIDDEN, and that is established: the picture's own
//       frames are copied across as they are stored, so its frame size,
//       frame rate, quality and HDR are the recording's own.
//
//    2. FRAMES ARE HIDDEN, or it cannot be established (several edits, a
//       speed change, more than one picture track, frames that cannot be
//       read): encoded again from exactly what plays, at the source's own
//       frame size, aiming at the source's own file size.
//
//  A trim made by copying keeps the frames before the cut that the first
//  shown frame depends on. "Nothing hidden" is judged by the frames
//  themselves: none stored wholly outside what plays.
//
//  THE SOUND IS ALWAYS ENCODED AGAIN, from exactly what plays, as it is
//  for Connected. Copying an untouched recording's sound across was
//  looked at again here and cannot be made safe. A cut leaves up to two
//  packets of real sound around it, and an untouched recording stores the
//  same amounts: the encoder's start-up before it and padding after it.
//  The file's figures do not tell them apart, and decoding what is stored
//  outside does not either. Measured on the Mac, 2027-01-01, as the
//  level of what is stored after the end of play: a cut's -13 to -23 dBFS;
//  an untouched recording's -48 dBFS; and a copy made here from exactly
//  what plays, which the tests show holds nothing from outside, -15 dBFS.
//  So "silence outside what plays" would refuse files that hold nothing
//  hidden and pass a quiet cut. The cost: one more AAC generation at
//  256 kbps, and a recording's second, switched-off soundtrack (Spatial
//  Audio) does not travel.
//

import Foundation
import AVFoundation

extension VideoShareCopy {

    struct OutsideCopy: Equatable {
        let url: URL
        let bytes: Int
        /// False when the picture's own frames were copied across.
        let pictureEncodedAgain: Bool
    }

    /// Makes the file for another app in `folder`, called `name` with the
    /// right extension. On any failure nothing of it is left there.
    static func makeOutsideCopy(of source: URL, in folder: URL, name: String,
                                scratch: URL = FileManager.default.temporaryDirectory) async throws -> OutsideCopy {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let asset = AVURLAsset(url: source, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
            if let stored = try await wholePicture(in: asset) {
                // In the recording's own kind of file, which holds whatever
                // its frames are.
                let kept = folder.appendingPathComponent(name)
                    .appendingPathExtension(source.pathExtension.lowercased() == "mov" ? "mov" : "mp4")
                do {
                    let copy = try await makeCopy(of: source, to: kept, scratch: scratch, as: .outsideUntouched(stored: stored))
                    return OutsideCopy(url: copy.url, bytes: copy.bytes, pictureEncodedAgain: false)
                } catch let failure as Failure {
                    // Frames that would not go across as they are, or a copy
                    // that failed its checks, can still be encoded again.
                    // Anything else would end the same way a second time.
                    switch failure {
                    case .failedChecks, .couldNotPrepare: break
                    default: throw failure
                    }
                }
            }
            try Task.checkCancellation()
            let made = folder.appendingPathComponent(name).appendingPathExtension("mp4")
            let copy = try await makeCopy(of: source, to: made, scratch: scratch,
                                          as: .outsideEncoded(targetBytes: Int64(fileBytes(source))))
            return OutsideCopy(url: copy.url, bytes: copy.bytes, pictureEncodedAgain: true)
        } catch {
            throw classify(error)
        }
    }

    /// What the picture stores, when it is established that it stores no
    /// frame outside what it plays; nil otherwise.
    static func wholePicture(in asset: AVAsset) async throws -> Storage? {
        let pictures = try await asset.loadTracks(withMediaType: .video)
        guard pictures.count == 1, let picture = pictures.first,
              let stored = try await storage(of: picture),
              stored.samplesBefore == 0, stored.samplesAfter == 0 else { return nil }
        return stored
    }
}
