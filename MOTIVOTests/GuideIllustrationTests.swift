import XCTest
import UIKit
@testable import Etudes

final class GuideIllustrationTests: XCTestCase {
    func testAboutUsesBothBundledAudioLicencesVerbatim() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("MOTIVO")
        XCTAssertEqual(AudioSoftwareLicence.allCases.map(\.title), ["Signalsmith Stretch", "Signalsmith Linear"])
        for licence in AudioSoftwareLicence.allCases {
            let source = folder.appendingPathComponent("Signalsmith-\(licence.rawValue)-LICENSE.txt")
            XCTAssertEqual(licence.notice, try String(contentsOf: source, encoding: .utf8))
            XCTAssertTrue(licence.notice.hasPrefix("MIT License"))
        }
    }

    @MainActor
    func testEveryIllustrationLoadsAndHasAnAccessibleDescription() throws {
        XCTAssertEqual(GuideFigure.allCases.count, 17)
        for figure in GuideFigure.allCases {
            let image = try XCTUnwrap(UIImage(named: figure.rawValue), figure.rawValue)
            XCTAssertGreaterThan(image.size.width * image.scale, 1000, figure.rawValue)
            XCTAssertFalse(figure.description.isEmpty, figure.rawValue)
        }
    }
}
