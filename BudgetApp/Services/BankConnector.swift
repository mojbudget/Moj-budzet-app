import Foundation

/// Модел за трансакција која стига од банкарски провајдер.
struct BankTransaction {
    let externalId: String
    let date: Date
    let merchant: String
    let amount: Double
    let isDebit: Bool
}

/// Протокол што секој банкарски конектор треба да го имплементира.
/// Замени `MockBankConnector` со реален PSD2 / Open Banking провајдер
/// (на пр. TrueLayer, Tink, Salt Edge, Plaid). Во Македонија тековно
/// најреално е преку aggregator кој поддржува локални банки или преку
/// CSV/PDF извештаи од e-banking.
protocol BankConnector {
    var isConnected: Bool { get }
    func connect() async throws
    func fetchNewTransactions(since: Date) async throws -> [BankTransaction]
}

/// Mock имплементација за време на развој.
final class MockBankConnector: BankConnector {
    private(set) var isConnected: Bool = false

    func connect() async throws {
        try await Task.sleep(nanoseconds: 500_000_000)
        isConnected = true
    }

    func fetchNewTransactions(since: Date) async throws -> [BankTransaction] {
        guard isConnected else { return [] }
        return [
            BankTransaction(externalId: UUID().uuidString, date: Date(), merchant: "VERO CENTAR", amount: 850, isDebit: true),
            BankTransaction(externalId: UUID().uuidString, date: Date().addingTimeInterval(-3600), merchant: "EVN HOME", amount: 2400, isDebit: true)
        ]
    }
}

/// Помошник кој добиените банкарски трансакции ги претвора во `Transaction` и
/// ги категоризира преку AI.
@MainActor
struct BankSyncService {
    let store: AppStore
    let connector: BankConnector
    let categorizer: AICategorizing

    func sync() async throws {
        if !connector.isConnected {
            try await connector.connect()
        }
        let since = store.state.transactions.first?.date ?? Date.distantPast
        let txs = try await connector.fetchNewTransactions(since: since)
        for bt in txs {
            let cat = await categorizer.categorize(
                merchant: bt.merchant,
                note: "",
                categories: store.state.categories
            )
            let t = Transaction(
                date: bt.date,
                merchant: bt.merchant,
                amount: bt.amount,
                kind: bt.isDebit ? .expense : .income,
                categoryId: cat.categoryId,
                subcategoryId: cat.subcategoryId,
                source: "Банка"
            )
            store.addTransaction(t)
        }
    }
}
