//
//  PhotoShareCopyTests.swift
//  MOTIVOTests
//
//  C-75 step 5, C-320. A photo that leaves the journal, through Connected
//  or to another app, goes as a copy holding the picture and nothing else.
//  The journal's file is never changed and is never what leaves.
//

import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import Etudes

/// A generated photo carrying what a Camera photo carries.
enum PhotoFixture {
    static let width = 240, height = 180

    static func write(_ type: UTType, to url: URL) throws {
        let context = try XCTUnwrap(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        for i in 0..<12 {
            context.setFillColor(CGColor(red: CGFloat(i) / 12, green: 0.4, blue: 1 - CGFloat(i) / 12, alpha: 1))
            context.fill(CGRect(x: i * 20, y: (i * 37) % 120, width: 60, height: 52))
        }
        let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil))
        let properties: [CFString: Any] = [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 12.5, kCGImagePropertyGPSLatitudeRef: "N",
                                            kCGImagePropertyGPSLongitude: 34.5, kCGImagePropertyGPSLongitudeRef: "E"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Maker", kCGImagePropertyTIFFModel: "Phone 1",
                                             kCGImagePropertyTIFFSoftware: "1.0", kCGImagePropertyTIFFDateTime: "2026:12:27 10:00:00",
                                             kCGImagePropertyTIFFArtist: "Someone"],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2026:12:27 10:00:00",
                                             kCGImagePropertyExifLensModel: "Phone 1 back camera",
                                             kCGImagePropertyExifUserComment: "at home", kCGImagePropertyExifFNumber: 1.8],
            kCGImagePropertyIPTCDictionary: [kCGImagePropertyIPTCCity: "Somewhere", kCGImagePropertyIPTCByline: ["Someone"]],
            kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGAuthor: "Someone", kCGImagePropertyPNGSoftware: "Camera"],
        ]
        CGImageDestinationAddImage(destination, try XCTUnwrap(context.makeImage()), properties as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
    }

    /// A PNG of noise, which does not compress: about four bytes a pixel.
    static func writeNoise(megapixels: Int, to url: URL) throws {
        let side = Int((Double(megapixels) * 1_000_000).squareRoot())
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15
        bytes.withUnsafeMutableBytes { raw in
            let words = raw.bindMemory(to: UInt64.self)
            for i in words.indices {
                state ^= state << 13; state ^= state >> 7; state ^= state << 17
                words[i] = state
            }
        }
        let context = try XCTUnwrap(bytes.withUnsafeMutableBytes { raw in
            CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        })
        let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try XCTUnwrap(context.makeImage()), nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
    }

    static func properties(_ url: URL) throws -> [String: Any] {
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
        return try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any])
    }

    static func pixels(_ url: URL) throws -> [UInt8] {
        let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
        let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = try XCTUnwrap(CGContext(
            data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return bytes
    }
}

final class PhotoShareCopyTests: XCTestCase {
    private var folder: URL!
    private static let formats: [(ext: String, type: UTType)] = [("jpg", .jpeg), ("heic", .heic), ("png", .png)]

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("photo-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: folder)
    }

    private func photo(_ ext: String, _ type: UTType) throws -> URL {
        let url = folder.appendingPathComponent("\(UUID().uuidString).\(ext)")
        try PhotoFixture.write(type, to: url)
        return url
    }

    private func shareFolders() throws -> Set<String> {
        Set(try FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path)
            .filter { $0.hasPrefix("share-") })
    }

    // MARK: - The copy

    func testLocationDeviceDateAndAuthorAreNotInTheCopy() throws {
        for (ext, type) in Self.formats {
            let source = try photo(ext, type)
            let before = try Data(contentsOf: source)
            let carried = PhotoShareCopy.problems(in: source)
            XCTAssertTrue(carried.contains("{GPS}"), "\(ext): the input must carry a location, or this proves nothing")
            XCTAssertTrue(carried.contains { $0.contains("Model") }, ext)
            XCTAssertTrue(carried.contains { $0.contains("DateTime") }, ext)

            let copy = try PhotoShareCopy.makeCopy(of: source, to: folder.appendingPathComponent("copy-\(ext).\(ext)"))
            XCTAssertEqual(PhotoShareCopy.problems(in: copy), [], ext)
            let properties = try PhotoFixture.properties(copy)
            XCTAssertNil(properties[kCGImagePropertyGPSDictionary as String], ext)
            XCTAssertNil(properties[kCGImagePropertyIPTCDictionary as String], ext)
            // Exposure settings say nothing about who or where, and still do not go.
            let exif = properties[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]
            XCTAssertNil(exif[kCGImagePropertyExifFNumber as String], ext)
            XCTAssertNil(exif[kCGImagePropertyExifUserComment as String], ext)

            XCTAssertEqual(try Data(contentsOf: source), before, "\(ext): the journal's file is not changed")
        }
    }

    func testThePictureItsSizeFormatAndWayUpAreKept() throws {
        for (ext, type) in Self.formats {
            let source = try photo(ext, type)
            let copy = try PhotoShareCopy.makeCopy(of: source, to: folder.appendingPathComponent("copy-\(ext).\(ext)"))
            let properties = try PhotoFixture.properties(copy)
            XCTAssertEqual((properties[kCGImagePropertyOrientation as String] as? NSNumber)?.intValue, 6, ext)
            XCTAssertEqual((properties[kCGImagePropertyPixelWidth as String] as? NSNumber)?.intValue, PhotoFixture.width, ext)
            XCTAssertEqual((properties[kCGImagePropertyPixelHeight as String] as? NSNumber)?.intValue, PhotoFixture.height, ext)
            let made = try XCTUnwrap(CGImageSourceCreateWithURL(copy as CFURL, nil))
            XCTAssertEqual(CGImageSourceGetType(made) as String?, type.identifier, ext)

            let wanted = try PhotoFixture.pixels(source), got = try PhotoFixture.pixels(copy)
            XCTAssertEqual(wanted.count, got.count, ext)
            if type == .png {
                XCTAssertEqual(wanted, got, "a PNG is the same picture exactly")
            } else {
                var squared = 0.0
                for i in wanted.indices { let d = Double(wanted[i]) - Double(got[i]); squared += d * d }
                let mean = squared / Double(wanted.count)
                XCTAssertGreaterThan(mean == 0 ? 99 : 10 * log10(255 * 255 / mean), 30, "\(ext): the picture is still the picture")
            }
        }
    }

    func testAFileThatIsNotAPictureIsRefusedAndLeavesNothing() throws {
        let broken = folder.appendingPathComponent("broken.jpg")
        try Data("not a photo".utf8).write(to: broken)
        let destination = folder.appendingPathComponent("out.jpg")
        XCTAssertThrowsError(try PhotoShareCopy.makeCopy(of: broken, to: destination)) {
            XCTAssertEqual($0 as? PhotoShareCopy.Failure, .unreadable)
            XCTAssertEqual($0.localizedDescription, "This photo couldn’t be prepared for sharing.")
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))

        let before = try shareFolders()
        XCTAssertThrowsError(try PhotoShareCopy.temporaryCopy(of: broken))
        XCTAssertEqual(try shareFolders(), before, "no folder is left behind")
    }

    func testTheCheckNamesWhatIdentifiesAndLeavesAnEncodersOwnNotesAlone() {
        for name in ["Make", "Model", "Software", "DateTime", "DateTimeOriginal", "OffsetTime", "HostComputer", "LensModel",
                     "BodySerialNumber", "CameraOwnerName", "Artist", "Copyright", "UserComment", "City", "creator", "Regions"] {
            XCTAssertTrue(PhotoShareCopy.identifies(name), name)
        }
        // Seen on a HEIC and a JPEG written here; none is about the taker.
        for name in ["Orientation", "TileLength", "TileWidth", "XResolution", "ColorSpace", "PixelXDimension", "InterlaceType"] {
            XCTAssertFalse(PhotoShareCopy.identifies(name), name)
        }
    }

    // MARK: - The routes

    func testOneCallPreparesAnyAttachmentForAnotherPerson() throws {
        let source = try photo("jpg", .jpeg)
        let prepared = try ManuscriptSketchFile.urlForAnotherPerson(source)
        defer { try? FileManager.default.removeItem(at: prepared.deletingLastPathComponent()) }
        XCTAssertNotEqual(prepared.standardizedFileURL, source.standardizedFileURL, "never the journal's own file")
        XCTAssertEqual(prepared.lastPathComponent, source.lastPathComponent)
        XCTAssertEqual(PhotoShareCopy.problems(in: prepared), [])

        // A recording or a video is handed over as it is by this call; a
        // Connected video gets its own copy at upload (`VideoShareCopy`).
        for name in ["clip.mov", "clip.mp4", "take.m4a", "take.wav"] {
            let url = folder.appendingPathComponent(name)
            XCTAssertEqual(try ManuscriptSketchFile.urlForAnotherPerson(url), url, name)
        }

        let broken = folder.appendingPathComponent("broken.heic")
        try Data("not a photo".utf8).write(to: broken)
        XCTAssertThrowsError(try ManuscriptSketchFile.urlForAnotherPerson(broken), "a photo is never handed over as it is")
        XCTAssertTrue(PhotoShareCopy.isPhoto(folder.appendingPathComponent("a.HEIF")))
        XCTAssertTrue(PhotoShareCopy.isPhoto(folder.appendingPathComponent("a.jpeg")))
        XCTAssertFalse(PhotoShareCopy.isPhoto(folder.appendingPathComponent("a.pdf")))
    }

    func testAnOutsideShareTakesTheCopy() throws {
        let source = try photo("heic", .heic)
        let outside = try OversizedShareVia.fileForOutsideShare(original: source, measured: nil)
        defer { try? FileManager.default.removeItem(at: outside.deletingLastPathComponent()) }
        XCTAssertNotEqual(outside.standardizedFileURL, source.standardizedFileURL)
        XCTAssertEqual(PhotoShareCopy.problems(in: outside), [])

        // From the too-large sheet as well.
        let item = OversizedShareItem(id: UUID(), kind: .image, name: "Stage", refusal: .tooLarge(bytes: 60_000_000), fileURL: source)
        let via = try XCTUnwrap(OversizedShareVia(item: item))
        XCTAssertEqual(PhotoShareCopy.problems(in: via.url), [])
        XCTAssertEqual(via.url.lastPathComponent, "Stage.heic")

        let broken = folder.appendingPathComponent("broken.png")
        try Data("not a photo".utf8).write(to: broken)
        XCTAssertNil(OversizedShareVia(item: OversizedShareItem(
            id: UUID(), kind: .image, name: "", refusal: .tooLarge(bytes: 60_000_000), fileURL: broken)),
                     "nothing leaves when the copy cannot be made")
    }

    func testEveryShareRouteGoesThroughTheCopy() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(name), encoding: .utf8)
        }
        // A send to a Person or Ensemble, and the flow's Outside Études.
        let flow = try source("ConnectedAttachmentShareUI.swift")
        XCTAssertTrue(flow.contains("localURL: try ManuscriptSketchFile.urlForAnotherPerson(item.url),"))
        XCTAssertTrue(flow.contains("OversizedShareVia.fileForOutsideShare("))
        // The Feed: the copy, or the entry stops before the post exists.
        let feed = try source("BackendShim.swift")
        let start = try XCTUnwrap(feed.range(of: "if item.kind.lowercased() == \"image\" || PhotoShareCopy.isPhoto(item.fileURL) {"))
        let branch = String(feed[start.lowerBound...].prefix(420))
        XCTAssertTrue(branch.contains("case .success(let copy): preparedUploads.append((item, copy))"))
        XCTAssertTrue(branch.contains("case .failure(let stuck): return .failure(stuck)"))
        let insert = try XCTUnwrap(feed.range(of: "let result = await send(path: \"rest/v1/posts\", method: \"POST\""))
        XCTAssertLessThan(start.lowerBound, insert.lowerBound, "a photo is judged before the post is created")
        let maker = try XCTUnwrap(feed.range(of: "private func makeConnectedPhotoCopy("))
        let made = String(feed[maker.lowerBound...].prefix(1_700))
        XCTAssertTrue(made.contains("try PhotoShareCopy.makeCopy(of: item.fileURL, to: destination)"))
        XCTAssertTrue(made.contains("Int64(bytes) <= ConnectedUploadLimit.bytes"), "the finished copy is what is measured")
        XCTAssertTrue(made.contains("temporaryFileURL: destination))"), "and the copy is removed after the upload")
    }

    // MARK: - What the person is told

    func testTheNoticeAndTheSheetSayItIsAPhoto() throws {
        XCTAssertEqual(StuckRecordingCopy.title(name: "", reason: .tooLarge, isPhoto: true), "A photo is too large to share.")
        XCTAssertEqual(StuckRecordingCopy.title(name: "", reason: .cannotPrepare, isPhoto: true),
                       "A photo couldn’t be prepared for sharing.")
        // Nothing to trim: the line under it does not send them to a trimmer.
        XCTAssertEqual(StuckRecordingCopy.message(reason: .tooLarge, isVideo: false, isPhoto: true), "It’s still in your journal.")
        XCTAssertEqual(StuckRecordingCopy.message(reason: .cannotPrepare, isVideo: false, isPhoto: true), "It’s still in your journal.")
        // A recording's and a video's wording is as it was.
        XCTAssertEqual(StuckRecordingCopy.title(name: "", reason: .tooLarge), "A recording is too large to share.")
        XCTAssertNil(StuckRecordingCopy.message(reason: .tooLarge, isVideo: false))
        XCTAssertEqual(StuckRecordingCopy.message(reason: .tooLarge, isVideo: true), "Open the entry to trim it.")

        // The too-large sheet's Share Outside Études: a copy that cannot be
        // made is said, not met with silence.
        XCTAssertEqual(OversizedShareCopy.couldNotPrepare(.image), "This photo couldn’t be prepared for sharing.")
        XCTAssertEqual(OversizedShareCopy.couldNotPrepare(.video), "This couldn’t be prepared for sharing.")
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("MOTIVO")
        let sheet = try String(contentsOf: root.appendingPathComponent("OversizedShare.swift"), encoding: .utf8)
        XCTAssertTrue(sheet.contains("if sharingVia == nil { shareViaError = OversizedShareCopy.couldNotPrepare(item.kind) }"))
        XCTAssertTrue(sheet.contains(".alert(shareViaError ?? \"\""))
    }
}
