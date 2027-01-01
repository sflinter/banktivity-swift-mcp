// Copyright (c) 2026 Steve Flinter. MIT License.

import CoreData
import Foundation
import Testing
@testable import BanktivityLib

@MainActor
@Suite("AccountDeletion", .serialized)
struct AccountDeletionTests {
    private func setUp() throws -> (TestVaultHelper.TestVault, AccountRepository) {
        let vault = try TestVaultHelper.createFreshVault()
        _ = try TestVaultHelper.seedCurrencies(in: vault.container)
        return (vault, AccountRepository(container: vault.container))
    }

    /// Banktivity stores these settings as keyed archives, which the engine passes through as data.
    private func archive(_ value: Any) throws -> NSData {
        try NSKeyedArchiver.archivedData(withRootObject: value, requiringSecureCoding: false) as NSData
    }

    @Test("deletes an unused account and leaves others")
    func deletesUnused() throws {
        let (vault, repo) = try setUp(); defer { TestVaultHelper.cleanup(vault) }
        let keep = try repo.create(name: "Keep", currencyCode: "USD")
        let gone = try repo.create(name: "Gone", currencyCode: "USD")
        #expect(try repo.deleteEmpty(accountId: gone.id).name == "Gone")
        #expect(try repo.list(includeHidden: true).map(\.id) == [keep.id])
    }

    @Test("refuses an account with transactions, a category and an unknown id")
    func refusesUsed() throws {
        let (vault, repo) = try setUp(); defer { TestVaultHelper.cleanup(vault) }
        let used = try repo.create(name: "Used", currencyCode: "USD")
        let category = try CategoryRepository(container: vault.container).create(name: "Food", type: "expense")
        let ctx = vault.container.viewContext
        let request = NSFetchRequest<NSManagedObject>(entityName: "PrimaryAccount")
        let account = try #require(try ctx.fetch(request).first)
        let line = NSEntityDescription.insertNewObject(forEntityName: "LineItem", into: ctx)
        line.setValue(UUID().uuidString, forKey: "pUniqueID")
        line.setValue(account, forKey: "pAccount")
        try ctx.save()
        #expect(throws: (any Error).self) { try repo.deleteEmpty(accountId: used.id) }
        #expect(throws: (any Error).self) { try repo.deleteEmpty(accountId: category.id) }
        #expect(throws: (any Error).self) { try repo.deleteEmpty(accountId: 999_999) }
        let ids = try repo.list(includeHidden: true).map(\.id)
        #expect(ids.contains(used.id) && ids.contains(category.id))
    }

    @Test("refuses an account that a template refers to by identifier")
    func refusesTemplateReference() throws {
        let (vault, repo) = try setUp(); defer { TestVaultHelper.cleanup(vault) }
        let account = try repo.create(name: "Scheduled", currencyCode: "USD")
        let ctx = vault.container.viewContext
        let uuid = try #require(try ctx.fetch(NSFetchRequest<NSManagedObject>(entityName: "PrimaryAccount")).first?.value(forKey: "pUniqueID") as? String)
        let line = NSEntityDescription.insertNewObject(forEntityName: "LineItemTemplate", into: ctx)
        line.setValue(uuid, forKey: "pAccountID")
        try ctx.save()
        #expect(throws: (any Error).self) { try repo.deleteEmpty(accountId: account.id) }
        #expect(try repo.list(includeHidden: true).contains { $0.id == account.id })
    }

    @Test("refuses an account listed in a budget")
    func refusesBudgetList() throws {
        let (vault, repo) = try setUp(); defer { TestVaultHelper.cleanup(vault) }
        let account = try repo.create(name: "Budgeted", currencyCode: "USD")
        let ctx = vault.container.viewContext
        let uuid = try #require(try ctx.fetch(NSFetchRequest<NSManagedObject>(entityName: "PrimaryAccount")).first?.value(forKey: "pUniqueID") as? String)
        let budget = NSEntityDescription.insertNewObject(forEntityName: "Budget", into: ctx)
        for (key, attribute) in budget.entity.attributesByName where !attribute.isOptional && budget.value(forKey: key) == nil {
            switch attribute.attributeType {
            case .stringAttributeType: budget.setValue("x", forKey: key)
            case .dateAttributeType: budget.setValue(Date(), forKey: key)
            case .transformableAttributeType: budget.setValue(try archive(DateComponents(month: 1, day: 1) as NSDateComponents), forKey: key)
            default: budget.setValue(0, forKey: key)
            }
        }
        budget.setValue(try archive([uuid] as NSArray), forKey: "pIncludedSourceAccountIDs")
        try ctx.save()
        #expect(throws: (any Error).self) { try repo.deleteEmpty(accountId: account.id) }
        #expect(try repo.list(includeHidden: true).contains { $0.id == account.id })
        budget.setValue(try archive([UUID().uuidString] as NSArray), forKey: "pIncludedSourceAccountIDs")
        try ctx.save()
        #expect(try repo.deleteEmpty(accountId: account.id).name == "Budgeted")
    }

    @Test("takes the account out of the sidebar list and keeps the others")
    func updatesSidebarGroup() throws {
        let (vault, repo) = try setUp(); defer { TestVaultHelper.cleanup(vault) }
        let account = try repo.create(name: "Listed", currencyCode: "USD")
        let ctx = vault.container.viewContext
        let uuid = try #require(try ctx.fetch(NSFetchRequest<NSManagedObject>(entityName: "PrimaryAccount")).first?.value(forKey: "pUniqueID") as? String)
        let type = "IGGCAccountingPrimaryAccount", old = Date(timeIntervalSinceReferenceDate: 0)
        let first = SidebarItems.ItemArchive(itemID: "FIRST", itemType: type), last = SidebarItems.ItemArchive(itemID: "LAST", itemType: type)
        func addGroup(_ name: String, _ items: NSData?) {
            let group = NSEntityDescription.insertNewObject(forEntityName: "Group", into: ctx)
            for key in ["pName", "pUniqueID"] { group.setValue(name, forKey: key) }
            for key in ["pCreationTime", "pModificationDate"] { group.setValue(old, forKey: key) }
            group.setValue(items, forKey: "pItems")
        }
        addGroup("accounts", try #require(SidebarItems.archive([first, .init(itemID: uuid, itemType: type), last])) as NSData)
        addGroup("other", try #require(SidebarItems.archive([first])) as NSData)
        addGroup("empty", nil)
        try ctx.save()
        #expect(try repo.deleteEmpty(accountId: account.id).name == "Listed")
        ctx.refreshAllObjects()
        let groups = try ctx.fetch(NSFetchRequest<NSManagedObject>(entityName: "Group"))
        for group in groups {
            let name = try #require(group.value(forKey: "pName") as? String)
            let stamped = try #require(group.value(forKey: "pModificationDate") as? Date) > old
            #expect(stamped == (name == "accounts"))
            let items = (group.value(forKey: "pItems") as? Data).flatMap { SidebarItems.items(in: $0) }
            #expect(items?.map(\.itemID) == (name == "accounts" ? ["FIRST", "LAST"] : name == "other" ? ["FIRST"] : nil))
            #expect(items?.allSatisfy { $0.itemType == type } ?? true)
        }
    }

    @Test("refuses when the sidebar list has an unknown layout")
    func refusesUnknownSidebar() throws {
        let (vault, repo) = try setUp(); defer { TestVaultHelper.cleanup(vault) }
        let account = try repo.create(name: "Listed", currencyCode: "USD")
        let ctx = vault.container.viewContext
        let uuid = try #require(try ctx.fetch(NSFetchRequest<NSManagedObject>(entityName: "PrimaryAccount")).first?.value(forKey: "pUniqueID") as? String)
        let group = NSEntityDescription.insertNewObject(forEntityName: "Group", into: ctx)
        for key in ["pName", "pUniqueID"] { group.setValue("accounts", forKey: key) }
        for key in ["pCreationTime", "pModificationDate"] { group.setValue(Date(), forKey: key) }
        group.setValue(try archive([uuid] as NSArray), forKey: "pItems")
        try ctx.save()
        #expect(throws: (any Error).self) { try repo.deleteEmpty(accountId: account.id) }
        #expect(try repo.list(includeHidden: true).contains { $0.id == account.id })
    }

    @Test("finds identifiers in encoded settings and treats unreadable data as in use")
    func encodedReferences() throws {
        let id = UUID().uuidString
        let archive = try NSKeyedArchiver.archivedData(withRootObject: ["accounts": [id]], requiringSecureCoding: false)
        let uuidArchive = try NSKeyedArchiver.archivedData(withRootObject: [NSUUID(uuidString: id)!], requiringSecureCoding: false)
        let other = try NSKeyedArchiver.archivedData(withRootObject: ["accounts": [UUID().uuidString]], requiringSecureCoding: false)
        #expect(AccountRepository.mayMention(archive, identifier: id))
        #expect(AccountRepository.mayMention(uuidArchive, identifier: id))
        #expect(!AccountRepository.mayMention(other, identifier: id))
        #expect(AccountRepository.mayMention(Data([0xFF, 0x00, 0x13]), identifier: id))
        #expect(!AccountRepository.mayMention(nil, identifier: id))
    }
}
