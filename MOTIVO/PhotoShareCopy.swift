//
//  PhotoShareCopy.swift
//  MOTIVO
//
//  C-75 step 5, C-320. The copy of a photo that leaves the journal, through
//  Connected or to another app: the picture and which way up it goes, and
//  nothing else. No location, device, lens, date, face regions or editing
//  history, and none of the extra images a camera stores beside the picture.
//
//  The picture is decoded and written again; nothing is copied across from
//  the original's metadata. Removing a named list of tags was measured and
//  dropped: it left exposure settings and face regions behind (Step 0,
//  Device B). The cost is the HDR brightness boost of a Camera photo, which
//  is stored as one of those extra images (accepted by Samuel, 2026-12-27).
//
//  The journal's own file is never changed, and the original is never what
//  is shared when the copy cannot be made.
//

import Foundation
import ImageIO
import UniformTypeIdentifiers

enum PhotoShareCopy {

    enum Failure: Error, Equatable, LocalizedError {
        case unreadable
        case cannotWrite
        /// The finished copy broke a rule below. Names only, no values.
        case failedChecks([String])

        var errorDescription: String? { "This photo couldn’t be prepared for sharing." }
    }

    /// Lossy formats are written once more at this quality (measured on
    /// Device B: no visible change, about the same size).
    static let quality = 0.92

    /// The photo formats Études stores.
    static func isPhoto(_ url: URL) -> Bool {
        switch MediaFormat.from(fileExtension: url.pathExtension) {
        case .jpeg, .png, .heic, .heif: return true
        default: return false
        }
    }

    /// The copy, in a folder of its own in the temporary directory, under
    /// the original's file name.
    static func temporaryCopy(of source: URL) throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("share-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        do {
            return try makeCopy(of: source, to: folder.appendingPathComponent(source.lastPathComponent))
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }

    /// Writes the copy of `source` at `destination`, in the same format. On
    /// any failure nothing is left at `destination`.
    @discardableResult
    static func makeCopy(of source: URL, to destination: URL) throws -> URL {
        guard let input = CGImageSourceCreateWithURL(source as CFURL, nil),
              CGImageSourceGetCount(input) > 0,
              let type = CGImageSourceGetType(input),
              let image = CGImageSourceCreateImageAtIndex(input, 0, nil) else { throw Failure.unreadable }
        let properties = CGImageSourceCopyPropertiesAtIndex(input, 0, nil) as? [CFString: Any]
        let orientation = properties?[kCGImagePropertyOrientation]

        try? FileManager.default.removeItem(at: destination)
        // HEIF is written as HEIC, the form of it this system encodes.
        let written = (type as String) == "public.heif" ? UTType.heic.identifier as CFString : type
        guard let output = CGImageDestinationCreateWithURL(destination as CFURL, written, 1, nil) else {
            throw Failure.cannotWrite
        }
        var options: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        if let orientation { options[kCGImagePropertyOrientation] = orientation }
        CGImageDestinationAddImage(output, image, options as CFDictionary)
        guard CGImageDestinationFinalize(output) else {
            try? FileManager.default.removeItem(at: destination)
            throw Failure.cannotWrite
        }

        var problems = Self.problems(in: destination)
        if let made = CGImageSourceCreateWithURL(destination as CFURL, nil),
           let after = CGImageSourceCopyPropertiesAtIndex(made, 0, nil) as? [CFString: Any] {
            func number(_ value: Any?) -> Int? { (value as? NSNumber)?.intValue }
            if number(after[kCGImagePropertyPixelWidth]) != image.width || number(after[kCGImagePropertyPixelHeight]) != image.height {
                problems.append("size changed")
            }
            // No orientation and "up" are the same picture.
            if (number(after[kCGImagePropertyOrientation]) ?? 1) != (number(orientation) ?? 1) { problems.append("turned") }
        }
        guard problems.isEmpty else {
            try? FileManager.default.removeItem(at: destination)
            throw Failure.failedChecks(problems)
        }
        return destination
    }

    // MARK: - The checks a copy must pass before it may leave

    /// True for the name of a detail that says where, when, with what or by
    /// whom a photo was taken. A written-again picture cannot carry one, so
    /// this is a tripwire, and it names what to look for, not what to allow:
    /// an encoder's own notes about the picture (its size, colour space,
    /// tiling) differ by format and system and must not stop a share.
    static func identifies(_ name: String) -> Bool {
        let n = name.lowercased()
        let parts = ["date", "time", "make", "model", "software", "hostcomputer", "lens", "serial", "owner", "artist",
                     "copyright", "creator", "author", "comment", "description", "documentname", "uniqueid", "city",
                     "location", "gps", "region"]
        return parts.contains { n.contains($0) }
    }

    /// Everything in `url` that says where, when, with what or by whom the
    /// photo was taken. Names only. Empty for a copy made here.
    static func problems(in url: URL) -> [String] {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else { return ["unreadable"] }
        var problems: [String] = []
        if CGImageSourceGetCount(source) != 1 { problems.append("\(CGImageSourceGetCount(source)) images") }

        // Whole groups a camera, phone or library writes.
        let groups = [kCGImagePropertyGPSDictionary, kCGImagePropertyIPTCDictionary, kCGImagePropertyExifAuxDictionary].map { $0 as String }
        for key in properties.keys where groups.contains(key) || key.hasPrefix("{Maker") { problems.append(key) }
        // Inside the groups an encoder also uses for the picture itself.
        for group in [kCGImagePropertyTIFFDictionary, kCGImagePropertyExifDictionary, kCGImagePropertyPNGDictionary] {
            guard let held = properties[group as String] as? [String: Any] else { continue }
            problems += held.keys.filter(identifies).map { "\(group) \($0)" }
        }

        // The extra images stored beside the picture: depth, mattes and the
        // HDR gain map, some of which show what the picture itself does not.
        let extras: [CFString] = [
            kCGImageAuxiliaryDataTypeHDRGainMap, kCGImageAuxiliaryDataTypeISOGainMap, kCGImageAuxiliaryDataTypeDepth,
            kCGImageAuxiliaryDataTypeDisparity, kCGImageAuxiliaryDataTypePortraitEffectsMatte,
            kCGImageAuxiliaryDataTypeSemanticSegmentationSkinMatte, kCGImageAuxiliaryDataTypeSemanticSegmentationHairMatte,
            kCGImageAuxiliaryDataTypeSemanticSegmentationTeethMatte, kCGImageAuxiliaryDataTypeSemanticSegmentationGlassesMatte,
            kCGImageAuxiliaryDataTypeSemanticSegmentationSkyMatte,
        ]
        for extra in extras where CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, extra) != nil {
            problems.append("extra image \((extra as String).replacingOccurrences(of: "kCGImageAuxiliaryDataType", with: ""))")
        }

        // Tags kept outside those groups (XMP): a city, an author, face
        // regions, an editing history. The system also reports the
        // picture's own facts here under "exif" and "tiff".
        if let metadata = CGImageSourceCopyMetadataAtIndex(source, 0, nil),
           let tags = CGImageMetadataCopyTags(metadata) as? [CGImageMetadataTag] {
            for tag in tags {
                let prefix = (CGImageMetadataTagCopyPrefix(tag) as String?) ?? ""
                let name = (CGImageMetadataTagCopyName(tag) as String?) ?? ""
                if !["exif", "tiff"].contains(prefix) || identifies(name) { problems.append("tag \(prefix):\(name)") }
            }
        }
        return problems.sorted()
    }
}
