import XCTest
@testable import Etudes

@MainActor
final class DirectDeliveryTests: XCTestCase {
    private let quartet = Ensemble(name: "Quartet", memberUserIDs: ["Ellis", "Robin", "Kai", "ROBIN"])
    private let reference = ConnectedAttachmentUploadReference(
        assetID: UUID(), storageBucket: "test", storagePath: "test", filename: "take.m4a",
        attachmentName: "Hall rehearsal", mimeType: "audio/mp4", byteCount: 42, pageCount: 0)

    private func roster(_ followers: [String] = ["ellis", "robin", "alex"],
                        owner: String = "me", missing: String? = nil, namesake: Bool = false,
                        ensembles: [Ensemble]? = nil) -> DeliveryRoster {
        let directory = ["ellis": "Ellis James", "robin": "Robin Shah", "kai": "Kai Morgan",
                         "alex": namesake ? "Ellis Brown" : "Alex Brown", "me": "Sender"]
            .filter { $0.key != missing }
            .map { id, name in DirectoryAccount(userID: id, accountID: nil, displayName: name, location: "London",
                                               avatarKey: nil, instruments: ["Cello"], avatarVersion: nil) }
        return DeliveryRoster(owner: owner, followers: followers,
                              directory: Dictionary(uniqueKeysWithValues: directory.map { ($0.id, $0) }),
                              ensembles: ensembles ?? [quartet])
    }

    private func review(_ roster: DeliveryRoster) -> DirectDelivery {
        let result = DirectDelivery(roster: roster)
        result.chooseGroup(roster.groups.first)
        return result
    }

    func testBackRetracesTheScoreAndAttachmentScreens() {
        for route in [DeliveryRoute.person, .ensemble] {
            XCTAssertEqual(route.previous(forScore: true), .destination)
            XCTAssertEqual(route.previous(forScore: false), .destination)
        }
        XCTAssertEqual(DeliveryRoute.destination.previous(forScore: true), .pageScope)
        XCTAssertNil(DeliveryRoute.destination.previous(forScore: false))
        XCTAssertNil(DeliveryRoute.pageScope.previous(forScore: true))
    }

    func testSharingErrorsGiveAnActionWithoutExposingRawServerText() {
        let error = ConnectedAttachmentError.missingUserID
        XCTAssertTrue(DeliveryMessage.loading(error).contains("Connected account"))
        XCTAssertEqual(DeliveryMessage.sending(error), DeliveryMessage.account)
        XCTAssertFalse(DeliveryMessage.sending(NetworkManager.NetworkError.httpError(
            status: 403, body: "sensitive")).contains("sensitive"))
    }

    func testPersonSelectsOneAndDisambiguatesFirstNames() {
        let person = DirectDelivery(roster: roster())
        XCTAssertTrue(person.selected.isEmpty)
        person.select("ellis")
        XCTAssertEqual(person.actionTitle, "Send to Ellis")
        person.select("robin")
        XCTAssertEqual(person.selected, ["robin"])
        person.select("kai")
        XCTAssertEqual(person.selected, ["robin"], "A directory entry alone is not approval")
        let second = DirectDelivery(roster: roster(namesake: true))
        second.select("ellis")
        XCTAssertEqual(second.actionTitle, "Send to Ellis James")
    }

    func testTicksOnlyAffectTheCurrentDelivery() {
        let list = roster(["ELLIS", "robin", "alex", "me"])
        let choice = review(list)
        XCTAssertEqual(choice.group?.countLabel, "2 of 3 members")
        XCTAssertEqual(choice.actionTitle, "Send to 2 people")
        for id in ["kai", "alex", "me", "unknown"] { choice.select(id) }
        XCTAssertEqual(choice.selected, ["ellis", "robin"])
        choice.select("robin")
        XCTAssertEqual(choice.actionTitle, "Send to 1 person")
        choice.select("ellis")
        XCTAssertTrue(choice.selected.isEmpty)
        choice.select("ellis")
        XCTAssertEqual(choice.selected, ["ellis"])
        choice.chooseGroup(nil)
        XCTAssertTrue(choice.selected.isEmpty)
        XCTAssertEqual(review(list).selected, ["ellis", "robin"])
        XCTAssertEqual(quartet.memberUserIDs, ["Ellis", "Robin", "Kai", "ROBIN"])
    }

    func testMissingDirectoryRowIsUnavailableAndNoSelectionCannotUpload() async throws {
        let choice = review(roster(["robin"], missing: "robin"))
        choice.select("robin")
        let sent = try await choice.send(refresh: { XCTFail(); return self.roster() },
                                         upload: { XCTFail(); return self.reference },
                                         deliver: { _, _ in XCTFail() })
        XCTAssertFalse(sent)
    }

    func testOnlyTickedPeopleReceiveTheFileOnce() async throws {
        let list = roster()
        let choice = review(list)
        choice.select("ellis")
        var uploads = 0
        var deliveries: [[String]] = []
        func attempt() async throws -> Bool {
            try await choice.send(refresh: { list }, upload: {
                uploads += 1
                choice.select("ellis")
                let duplicate = try await attempt()
                XCTAssertFalse(duplicate)
                return self.reference
            }, deliver: { _, ids in deliveries.append(ids) })
        }
        let first = try await attempt()
        let again = try await attempt()
        XCTAssertTrue(first)
        XCTAssertFalse(again)
        XCTAssertEqual(uploads, 1)
        XCTAssertEqual(deliveries, [["robin"]])
    }

    func testEqualCountDifferentPeoplePausesBeforeUploadAndPreservesExclusions() async throws {
        let choice = review(roster())
        choice.select("ellis")
        let updated = roster(["ellis", "kai"])
        let sent = try await choice.send(refresh: { updated },
                                         upload: { XCTFail(); return self.reference },
                                         deliver: { _, _ in XCTFail() })
        XCTAssertFalse(sent)
        XCTAssertTrue(choice.needsConfirmation)
        XCTAssertTrue(choice.selected.isEmpty, "Do not add Kai or retick Ellis")
        choice.select("kai")
        let early = try await choice.send(refresh: { updated },
                                          upload: { XCTFail(); return self.reference },
                                          deliver: { _, _ in XCTFail() })
        XCTAssertFalse(early)
        choice.confirmRecipients()
        let retried = try await choice.send(refresh: { updated }, upload: { self.reference },
                                            deliver: { _, ids in XCTAssertEqual(ids, ["kai"]) })
        XCTAssertTrue(retried)
    }

    func testRechecksAfterUploadAndStopsIfPersonIsNoLongerAvailable() async throws {
        var list = roster()
        let choice = DirectDelivery(roster: list)
        choice.select("ellis")
        let sent = try await choice.send(refresh: { list }, upload: {
            list = self.roster(missing: "ellis")
            return self.reference
        }, deliver: { _, _ in XCTFail() })
        XCTAssertFalse(sent)
        XCTAssertTrue(choice.needsConfirmation)
        XCTAssertTrue(choice.selected.isEmpty)
    }

    func testChangeDuringUploadRequiresReviewWithoutUploadingTheFileTwice() async throws {
        var list = roster()
        let choice = review(list)
        var uploads = 0
        var deliveries: [[String]] = []
        func send() async throws -> Bool {
            try await choice.send(refresh: { list }, upload: {
                uploads += 1
                list = self.roster(["ellis", "kai"])
                return self.reference
            }, deliver: { ref, ids in
                XCTAssertEqual(ref.assetID, self.reference.assetID)
                deliveries.append(ids)
            })
        }
        let first = try await send()
        XCTAssertFalse(first)
        XCTAssertTrue(deliveries.isEmpty)
        XCTAssertEqual(choice.selected, ["ellis"])
        XCTAssertTrue(choice.needsConfirmation)
        choice.confirmRecipients()
        let second = try await send()
        XCTAssertTrue(second)
        XCTAssertEqual(uploads, 1)
        XCTAssertEqual(deliveries, [["ellis"]])
    }

    private var conflict: NetworkManager.NetworkError {
        .httpError(status: 409, body: #"{"code":"23505","message":"duplicate key value violates unique constraint \"connected_attachments_asset_recipient_unique\""}"#)
    }

    func testLostReplyRetriesTheSameBatchWithoutUploadingOrDeliveringTwice() async throws {
        let list = roster()
        var discarded = false
        let choice = DirectDelivery(roster: list, discardUnused: { _ in discarded = true })
        choice.chooseGroup(list.groups.first)
        var calls = 0
        var recipients = [[String]]()
        func send() async throws -> Bool {
            try await choice.send(refresh: { list }, upload: { calls += 1; return self.reference },
                                  deliver: { ref, ids in
                XCTAssertEqual(ref.assetID, self.reference.assetID)
                recipients.append(ids)
                if recipients.count == 1 { throw URLError(.timedOut) }
                throw self.conflict
            })
        }
        do { _ = try await send(); XCTFail() } catch { XCTAssertTrue(choice.outcomeUnknown) }
        let retried = try await send()
        XCTAssertTrue(retried)
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(recipients, [["ellis", "robin"], ["ellis", "robin"]])
        choice.close()
        XCTAssertFalse(discarded)
    }

    func testAFirstConflictAndAnUnrelatedConflictAreNotSuccess() async throws {
        let list = roster()
        let choice = review(list)
        let other = NetworkManager.NetworkError.httpError(status: 409, body: #"{"code":"23505","message":"different key"}"#)
        for error in [conflict, other] {
            do {
                _ = try await choice.send(refresh: { list }, upload: { self.reference },
                                          deliver: { _, _ in throw error })
                XCTFail("A different conflict must surface")
            } catch { XCTAssertTrue(choice.outcomeUnknown) }
        }
    }

    func testDifferentAudienceAfterTimeoutNeverReusesThatUpload() async throws {
        let list = roster()
        var abandoned = [UUID]()
        let choice = DirectDelivery(roster: list, discardUnused: { abandoned.append($0.assetID) })
        choice.select("ellis")
        do {
            _ = try await choice.send(refresh: { list }, upload: { self.reference },
                                      deliver: { _, _ in throw URLError(.timedOut) })
            XCTFail()
        } catch { XCTAssertTrue(choice.outcomeUnknown) }
        choice.select("robin")
        let next = ConnectedAttachmentUploadReference(assetID: UUID(), storageBucket: "test", storagePath: "next",
            filename: "take.m4a", attachmentName: nil, mimeType: "audio/mp4", byteCount: 42, pageCount: 0)
        let sent = try await choice.send(refresh: { list }, upload: { next }, deliver: { file, ids in
            XCTAssertEqual(file.assetID, next.assetID)
            XCTAssertEqual(ids, ["robin"])
        })
        XCTAssertTrue(sent)
        XCTAssertTrue(abandoned.isEmpty)
    }

    func testClosingAfterRosterChangeOrFailedRefreshReleasesOnlyTheUnusedUploadOnce() async {
        for failed in [true, false] {
            var list = roster()
            var abandoned = [UUID]()
            let choice = DirectDelivery(roster: list, discardUnused: { ref in
                XCTAssertEqual(ref, self.reference)
                abandoned.append(ref.assetID)
            })
            choice.chooseGroup(list.groups.first)
            var uploaded = false
            _ = try? await choice.send(refresh: {
                if failed && uploaded { throw URLError(.notConnectedToInternet) }
                return list
            }, upload: {
                uploaded = true
                list = self.roster(["ellis"])
                return self.reference
            }, deliver: { _, _ in XCTFail() })
            choice.close()
            choice.close()
            XCTAssertEqual(abandoned, [reference.assetID])
            let sent = try? await choice.send(refresh: { XCTFail(); return list },
                                              upload: { XCTFail(); return self.reference }, deliver: { _, _ in XCTFail() })
            XCTAssertEqual(sent, false)
        }
    }

    func testDismissedDuringUploadReleasesFileAndSkipsDelivery() async throws {
        let list = roster()
        var released = [UUID]()
        let choice = DirectDelivery(roster: list) { released.append($0.assetID) }
        choice.select("robin")
        let sent = try await choice.send(refresh: { list }, upload: {
            choice.close()
            return self.reference
        }, deliver: { _, _ in XCTFail() })
        XCTAssertFalse(sent)
        XCTAssertEqual(released, [reference.assetID])
    }

    func testBackAfterExplicitRefusalReleasesTheUnusedFile() async {
        let list = roster()
        var released = [UUID]()
        let choice = DirectDelivery(roster: list) { released.append($0.assetID) }
        choice.chooseGroup(list.groups.first)
        _ = try? await choice.send(refresh: { list }, upload: { self.reference }, deliver: { _, _ in
            throw NetworkManager.NetworkError.httpError(status: 403, body: #"{"code":"42501","message":"refused"}"#)
        })
        choice.chooseGroup(nil)
        XCTAssertEqual(released, [reference.assetID])
        choice.close()
        XCTAssertEqual(released.count, 1)
    }

    func testRejectionAfterTimeoutCannotProveTheFirstRequestFailed() async {
        for timeout in [false, true] {
            let list = roster()
            var abandoned = [UUID]()
            let choice = DirectDelivery(roster: list, discardUnused: { abandoned.append($0.assetID) })
            choice.select("robin")
            if timeout {
                _ = try? await choice.send(refresh: { list }, upload: { self.reference },
                                           deliver: { _, _ in throw URLError(.timedOut) })
            }
            _ = try? await choice.send(refresh: { list }, upload: { self.reference }, deliver: { _, _ in
                throw NetworkManager.NetworkError.httpError(status: 403, body: #"{"code":"42501","message":"refused"}"#)
            })
            choice.close()
            XCTAssertEqual(abandoned, timeout ? [] : [reference.assetID])
        }
    }

    func testDeletedGroupCannotFallThroughToPersonDelivery() async throws {
        let choice = review(roster())
        let sent = try await choice.send(refresh: { self.roster(ensembles: []) },
                                         upload: { XCTFail(); return self.reference },
                                         deliver: { _, _ in XCTFail() })
        XCTAssertFalse(sent)
        XCTAssertNil(choice.group)
        XCTAssertTrue(choice.selected.isEmpty)
    }

    func testFailedRefreshAndChangedOwnerBothStopTheSend() async {
        let choice = review(roster())
        for offline in [true, false] {
            do {
                _ = try await choice.send(refresh: {
                    if offline { throw URLError(.notConnectedToInternet) }
                    return self.roster(owner: "different")
                }, upload: { XCTFail(); return self.reference }, deliver: { _, _ in XCTFail() })
                XCTFail("Should stop with an error")
            } catch {
                XCTAssertFalse(choice.isSending)
                XCTAssertEqual(choice.selected, ["ellis", "robin"])
            }
        }
    }

    func testItemNamesTheFileOrSelectedPages() {
        XCTAssertEqual(DeliveryItem(title: "Take 2", kind: .audio).subtitle, "Audio")
        XCTAssertEqual(DeliveryItem(title: "Warm up", kind: .file, isList: true).subtitle, "List")
        XCTAssertEqual(DeliveryItem(title: "Score", kind: .pdf, pages: [4]).subtitle, "PDF · Page 4")
        XCTAssertEqual(DeliveryItem(title: "Score", kind: .pdf, pages: [2, 3]).subtitle, "PDF · Pages 2–3")
        XCTAssertEqual(DeliveryItem(title: "Score", kind: .pdf, pages: [2, 4]).subtitle, "PDF · Pages 2, 4")
    }
}
