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

    @Test("updating start date also updates the effective native start date")
    func updateStoresEffectiveStartDate() throws {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }

        let template = try TemplateRepository(container: vault.container)
            .create(title: "Synthetic scheduled template", amount: 5)
        let repository = ScheduledTransactionRepository(container: vault.container)
        let schedule = try repository.create(templateId: template.id, startDate: "2027-03-15", repeatInterval: 30)
        #expect(try repository.update(scheduleId: schedule.id, startDate: "2027-04-15"))

        #expect(try effectiveStartDate(repository, id: schedule.id) == "2027-04-15")
        #expect(try recurringFirstDate(repository, id: schedule.id) == "2027-04-15")
    }
}
