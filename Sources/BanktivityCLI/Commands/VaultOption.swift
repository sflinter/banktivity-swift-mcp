// Copyright (c) 2026 Steve Flinter. MIT License.

import ArgumentParser
import BanktivityLib

enum OutputFormat: String, ExpressibleByArgument, CaseIterable, Sendable {
    case json
    case compact
}

struct GlobalOptions: ParsableArguments {
    @Option(name: .long, help: "Path to .bank8 vault (or set BANKTIVITY_FILE_PATH)")
    var vault: String?

    @Option(name: .long, help: "Output format: json (pretty-printed) or compact (single-line)")
    var format: OutputFormat = .json
}

/// For commands that report totals in one currency (net worth, summary).
struct ReportingCurrencyOptions: ParsableArguments {
    @Option(
        name: .long,
        help: "Currency to report totals in, as an ISO 4217 code such as USD (or set BANKTIVITY_REPORTING_CURRENCY; default EUR)")
    var reportingCurrency: String?

    func validate() throws {
        if let reportingCurrency, !ReportingCurrency.isKnown(reportingCurrency) {
            throw ValidationError("Unknown currency code '\(reportingCurrency)' for --reporting-currency")
        }
    }

    /// The flag if given, else the environment variable, else the default.
    /// An unknown code in the environment falls back with a warning on stderr,
    /// as the MCP server does.
    func resolve() -> String {
        let configuration = ReportingCurrency.configuration(explicit: reportingCurrency)
        if let warning = configuration.warning { writeStderr(warning) }
        return configuration.code
    }
}
