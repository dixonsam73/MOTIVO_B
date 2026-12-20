import AVFoundation

/// Applies to one finished take. While reviewing, only the picture turns.
struct VideoReviewRotation: Equatable, Sendable {
    private(set) var degrees = 0

    mutating func turnClockwise() {
        degrees = (degrees + 90) % 360
    }

    func previewSize(in space: CGSize) -> CGSize {
        degrees % 180 == 0 ? space : CGSize(width: space.height, height: space.width)
    }

    /// The recorder writes a self-contained MOV. Edit the header of a separate
    /// copy so the original stays playable until staging accepts the new file.
    @concurrent
    func fileForSaving(_ original: URL) async throws -> URL {
        guard degrees != 0 else { return original }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
        try FileManager.default.copyItem(at: original, to: copy)
        do {
            // Select the throwing initialiser, not AVMovie's inherited overload.
            let movie = try AVMutableMovie(url: copy, options: nil, error: ())
            guard let video = movie.tracks(withMediaType: .video).first else {
                throw AVError(.noSourceTrack)
            }
            let turn = CGAffineTransform(rotationAngle: CGFloat(degrees) * .pi / 180)
            let rotated = video.preferredTransform.concatenating(turn)
            let bounds = CGRect(origin: .zero, size: video.naturalSize).applying(rotated)
            let transform = rotated.concatenating(CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY))
            video.preferredTransform = transform
            try movie.writeHeader(to: copy, fileType: .mov, options: .addMovieHeaderToDestination)
            return copy
        } catch {
            try? FileManager.default.removeItem(at: copy)
            throw error
        }
    }
}
