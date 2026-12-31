import CoreData
import Foundation
import Testing
@testable import BanktivityLib

@MainActor
@Suite("ScheduledTransactionRepository", .serialized)
struct ScheduledTransactionRepositoryTests {
    private func effectiveStartDate(_ repository: ScheduledTransactionRepository, id: Int) throws -> String? {
        try repository.performRead { context in
            guard let object = try repository.fetchByPK(entityName: "ScheduledTemplateSelector", pk: id, in: context),
                  let timestamp = BaseRepository.dateValue(object, "pEffectiveDateStart") else { return nil }
            return DateConversion.toISO(timestamp)
        }
    }

    private func recurringFirstDate(_ repository: ScheduledTransactionRepository, id: Int) throws -> String? {
        try repository.performRead { context in
            guard let object = try repository.fetchByPK(entityName: "ScheduledTemplateSelector", pk: id, in: context),
                  let recurring = BaseRepository.relatedObject(object, "pRecurringTransaction"),
                  let timestamp = BaseRepository.dateValue(recurring, "pFirstUnprocessedEventDate") else { return nil }
            return DateConversion.toISO(timestamp)
        }
    }

    @Test("create stores the effective native start date")
    func createStoresEffectiveStartDate() throws {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }

        let template = try TemplateRepository(container: vault.container)
            .create(title: "Synthetic scheduled template", amount: 5)
        let repository = ScheduledTransactionRepository(container: vault.container)
        let schedule = try repository.create(templateId: template.id, startDate: "2027-03-15", repeatInterval: 30)

        #expect(schedule.startDate == "2027-03-15")
        #expect(try effectiveStartDate(repository, id: schedule.id) == "2027-03-15")
        #expect(try recurringFirstDate(repository, id: schedule.id) == "2027-03-15")
    }

    private func recurringModified(_ repository: ScheduledTransactionRepository, id: Int) throws -> Double {
        try repository.performRead { context in
            let object = try #require(try repository.fetchByPK(entityName: "ScheduledTemplateSelector", pk: id, in: context))
            let recurring = try #require(BaseRepository.relatedObject(object, "pRecurringTransaction"))
            return try #require(BaseRepository.dateValue(recurring, "pModificationDate"))
        }
    }

    @Test("updating start date also updates the effective native start date")
    func updateStoresEffectiveStartDate() throws {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }

        let template = try TemplateRepository(container: vault.container)
            .create(title: "Synthetic scheduled template", amount: 5)
        let repository = ScheduledTransactionRepository(container: vault.container)
        let schedule = try repository.create(templateId: template.id, startDate: "2027-03-15", repeatInterval: 30)
        let modifiedBefore = try recurringModified(repository, id: schedule.id)
        #expect(try repository.update(scheduleId: schedule.id, startDate: "2027-04-15"))

        #expect(try effectiveStartDate(repository, id: schedule.id) == "2027-04-15")
        #expect(try recurringFirstDate(repository, id: schedule.id) == "2027-04-15")
        // Banktivity uploads a record only when its modification date moves.
        #expect(try recurringModified(repository, id: schedule.id) > modifiedBefore)
    }

    /// A schedule starting 2027-03-15, for the update tests.
    private func makeSchedule(_ vault: TestVaultHelper.TestVault) throws -> (ScheduledTransactionRepository, ScheduledTransactionDTO) {
        let template = try TemplateRepository(container: vault.container)
            .create(title: "Synthetic scheduled template", amount: 5)
        let repository = ScheduledTransactionRepository(container: vault.container)
        return (repository, try repository.create(templateId: template.id, startDate: "2027-03-15", repeatInterval: 30))
    }

    @Test("the next event follows an explicit next date, else a new start date",
          arguments: [("2027-04-15", nil, "2027-04-15"), (nil, "2027-05-15", "2027-05-15"),
                      ("2027-01-15", "2027-05-15", "2027-05-15")] as [(String?, String?, String)])
    func nextEventDate(start: String?, next: String?, expected: String) throws {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }
        let (repository, schedule) = try makeSchedule(vault)
        #expect(try repository.update(scheduleId: schedule.id, startDate: start, nextDate: next))
        #expect(try recurringFirstDate(repository, id: schedule.id) == expected)
        #expect(try repository.get(scheduleId: schedule.id)?.nextDate == expected)
        #expect(try effectiveStartDate(repository, id: schedule.id) == start ?? "2027-03-15")
    }

    // Banktivity syncs a schedule inside its template's record, found by the
    // template's modification date.
    @Test("creating, updating and deleting a schedule each mark its template modified")
    func scheduleChangesMarkTemplate() throws {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }
        let template = try TemplateRepository(container: vault.container)
            .create(title: "Synthetic scheduled template", amount: 5)
        let repository = ScheduledTransactionRepository(container: vault.container)
        func modified() throws -> Double {
            try repository.performRead { context in
                let object = try #require(try repository.fetchByPK(entityName: "TransactionTemplate", pk: template.id, in: context))
                return try #require(BaseRepository.dateValue(object, "pModificationDate"))
            }
        }
        var last = try modified()
        let schedule = try repository.create(templateId: template.id, startDate: "2027-03-15")
        #expect(try modified() > last)
        last = try modified()
        #expect(try repository.update(scheduleId: schedule.id, reminderDays: 3))
        #expect(try modified() > last)
        last = try modified()
        #expect(try repository.delete(scheduleId: schedule.id))
        #expect(try modified() > last)
    }
}
