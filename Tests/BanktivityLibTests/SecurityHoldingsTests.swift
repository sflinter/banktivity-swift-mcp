// Copyright (c) 2026 Steve Flinter. MIT License.

import CoreData
import Foundation
import Testing
@testable import BanktivityLib

/// A holding's cost basis comes from the security line's `pAmount`, whose sign
/// depends on the transaction type: Banktivity stores a buy's as negative and a
/// Move Shares In's as positive (#68).
@Suite("Security holdings cost basis", .serialized)
@MainActor
struct SecurityHoldingsTests {

    /// Writes each movement in order and returns the one resulting holding.
    private func holding(
        after movements: [(type: String, shares: Double, amount: Double)]
    ) throws -> SecurityHoldingDTO {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }
        let container = vault.container
        let currencies = try TestVaultHelper.seedCurrencies(in: container)
        _ = try TestVaultHelper.seedTransactionTypes(in: container)
        let ctx = container.viewContext
        for (name, base) in [("Move Shares In", 210), ("Transfer Shares", 212), ("Split Shares", 250)] {
            let type = NSEntityDescription.insertNewObject(forEntityName: "TransactionType", into: ctx)
            type.setValue(Int16(base), forKey: "pBaseType")
            type.setValue(name, forKey: "pName")
            type.setValue(UUID().uuidString, forKey: "pUniqueID")
            type.setValue(Date(), forKey: "pCreationTime")
            type.setValue(Date(), forKey: "pModificationDate")
        }
        try ctx.save()
        let account = try TestVaultHelper.seedInvestmentAccount(in: container, currency: currencies.usd)
        _ = try TestVaultHelper.seedSecurity(in: container, symbol: "TEST", currency: currencies.usd)

        let repo = SecurityRepository(container: container)
        for (index, movement) in movements.enumerated() {
            _ = try repo.createShareAdjustment(
                accountId: BaseRepository.extractPK(from: account.objectID), symbol: "TEST",
                shares: movement.shares, date: "2026-01-0\(index + 1)",
                amount: movement.amount, transactionType: movement.type)
        }
        let holdings = try repo.getHoldings()
        #expect(holdings.count == 1)
        return try #require(holdings.first)
    }

    @Test("Shares moved or transferred in add their amount to the basis, whatever its sign",
          arguments: ["move-shares-in", "transfer-shares"], [1000.0, -1000.0])
    func moveInBasisIsPositive(type: String, amount: Double) throws {
        let result = try holding(after: [(type, 100, amount)])
        #expect(result.shares == 100)
        #expect(result.costBasis == 1000)
    }

    @Test("A buy and a move-in add up")
    func buyPlusMoveIn() throws {
        let result = try holding(after: [("buy", 10, -200), ("move-shares-in", 100, 1000)])
        #expect(result.shares == 110)
        #expect(result.costBasis == 1200)
    }

    @Test("A split adds shares and no basis")
    func splitAddsNoBasis() throws {
        let result = try holding(after: [("buy", 10, -200), ("split-shares", 10, 50)])
        #expect(result.shares == 20)
        #expect(result.costBasis == 200)
    }
}
