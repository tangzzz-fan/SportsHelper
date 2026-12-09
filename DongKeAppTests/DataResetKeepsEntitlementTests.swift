import Foundation
import StoreKitTest
import SwiftData
import Testing

@testable import DongKe
import DongKeCore

@MainActor
struct DataResetKeepsEntitlementTests {
    @Test("清空全部训练数据后，Pro 权益与免费额度都不受影响")
    func resetKeepsEntitlementAndQuota() async throws {
        let session = try SKTestSessionForReset.make()
        let service = StoreKitService()
        service.activate()
        _ = try await session.buyProduct(identifier: ProProductID.Plan.lifetime.productID)
        let deadline = Date().addingTimeInterval(5)
        while service.tier != .pro(source: .lifetime), Date() < deadline {
            await service.refreshEntitlements()
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        #expect(service.tier == .pro(source: .lifetime))

        let secrets = ResetRecordingSecrets()
        let store = FreeUsageStore(secrets: secrets)
        store.recordImport(source: .pasteText)

        let container = try ModelContainer(
            for: SessionEntity.self, SetLogEntity.self, ProfileEntity.self,
            PlanEntity.self, UserExerciseEntity.self, MicroDoseEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let defaults = try #require(UserDefaults(suiteName: "dk.reset.\(UUID().uuidString)"))
        await DataResetService.clearAll(
            context: container.mainContext,
            defaults: defaults,
            secrets: secrets
        )

        #expect(store.snapshot.importCount == 1)
        await service.refreshEntitlements()
        #expect(service.tier == .pro(source: .lifetime))
    }
}

@MainActor
private enum SKTestSessionForReset {
    static func make() throws -> SKTestSession {
        let session = try SKTestSession(configurationFileNamed: "DongKe")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        return session
    }
}

private final class ResetRecordingSecrets: SecretStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: String] = [:]

    func secret(for account: String) -> String? {
        lock.withLock { storage[account] }
    }

    func store(_ secret: String?, for account: String) throws {
        lock.withLock { storage[account] = secret }
    }
}
