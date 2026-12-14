// Copyright (c) 2026 Steve Flinter. MIT License.

import CoreData
import Foundation
import Testing
@testable import BanktivityLib

// Runs on the main actor: see TestVaultHelper for why every suite that
// touches a view context has to.
@MainActor
@Suite("Reporting currency")
struct ReportingCurrencyTests {

    @Test("validates reporting currency codes with EUR fallback")
    func validatesReportingCurrencyCodes() {
        #expect(ReportingCurrency.resolve(nil) == "EUR")
        #expect(ReportingCurrency.resolve("") == "EUR")
        #expect(ReportingCurrency.resolve(" kzt ") == "KZT")
        #expect(ReportingCurrency.resolve("usd") == "USD")
        #expect(ReportingCurrency.resolve("ZZZ") == "EUR")
    }

    @Test("the flag wins over the environment variable, and either beats the default")
    func configurationPrecedence() {
        let key = ReportingCurrency.environmentVariable
        #expect(ReportingCurrency.configuration(environment: [:]) == .init(code: "EUR", warning: nil))
        #expect(ReportingCurrency.configuration(environment: [key: " usd "]) == .init(code: "USD", warning: nil))
        #expect(ReportingCurrency.configuration(explicit: "gbp", environment: [key: "USD"]) == .init(code: "GBP", warning: nil))
        // A blank flag or variable counts as not given.
        #expect(ReportingCurrency.configuration(explicit: " ", environment: [key: "USD"]).code == "USD")
        #expect(ReportingCurrency.configuration(environment: [key: ""]) == .init(code: "EUR", warning: nil))
    }

    @Test("an unknown code falls back to the default and says where it came from")
    func configurationWarnsOnUnknownCode() throws {
        let key = ReportingCurrency.environmentVariable
        let fromEnvironment = ReportingCurrency.configuration(environment: [key: "ZZZ"])
        #expect(fromEnvironment.code == "EUR")
        let warning = try #require(fromEnvironment.warning)
        #expect(warning.contains(key) && warning.contains("ZZZ") && warning.contains("EUR"))

        let fromFlag = ReportingCurrency.configuration(explicit: "nope", environment: [key: "USD"])
        #expect(fromFlag.code == "EUR")
        #expect(try #require(fromFlag.warning).contains("--reporting-currency"))

        #expect(ReportingCurrency.isKnown(" usd "))
        #expect(!ReportingCurrency.isKnown("ZZZ"))
        #expect(!ReportingCurrency.isKnown(""))
    }

    @Test("net worth aggregate formatting uses configured reporting currency")
    func netWorthUsesConfiguredReportingCurrency() throws {
        let vault = try TestVaultHelper.createFreshVault()
        defer { TestVaultHelper.cleanup(vault) }

        let ctx = vault.container.viewContext
        let account = NSEntityDescription.insertNewObject(forEntityName: "PrimaryAccount", into: ctx)
        account.setValue("KZT Checking", forKey: "pName")
        account.setValue("KZT Checking", forKey: "pFullName")
        account.setValue(UUID().uuidString, forKey: "pUniqueID")
        account.setValue(AccountClass.checking, forKey: "pAccountClass")
        account.setValue(false, forKey: "pHidden")
        account.setValue(Date(), forKey: "pCreationTime")
        account.setValue(Date(), forKey: "pModificationDate")

        let lineItem = NSEntityDescription.insertNewObject(forEntityName: "LineItem", into: ctx)
        lineItem.setValue(account, forKey: "pAccount")
        lineItem.setValue(NSDecimalNumber(value: 12_345.67), forKey: "pTransactionAmount")
        lineItem.setValue(Date(), forKey: "pCreationTime")
        try ctx.save()

        let accounts = AccountRepository(container: vault.container, reportingCurrency: "KZT")
        let netWorth = try accounts.getNetWorth()

        let assets = try #require(netWorth.formattedAssets)
        let total = try #require(netWorth.formattedNetWorth)
        #expect(assets.contains("₸") || assets.contains("KZT"))
        #expect(total.contains("₸") || total.contains("KZT"))
    }
}
