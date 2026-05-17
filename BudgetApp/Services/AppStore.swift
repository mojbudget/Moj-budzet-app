import Foundation
import SwiftUI
import Combine

/// Главен observable store кој ги чува сите податоци и ги перзистира на диск.
@MainActor
final class AppStore: ObservableObject {
    @Published var state: PersistedState {
        didSet { save() }
    }

    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = docs.appendingPathComponent("budget_state.json")

        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) {
            self.state = decoded
        } else {
            self.state = PersistedState()
        }
    }

    // MARK: - Computed

    var isOnboarded: Bool { state.isOnboarded }

    var currentBalance: Double {
        state.initialBalance + state.transactions.reduce(0) { acc, t in
            acc + (t.kind == .income ? t.amount : -t.amount)
        }
    }

    var totalExpenses: Double {
        state.transactions.filter { $0.kind == .expense }.reduce(0) { $0 + $1.amount }
    }

    var totalIncome: Double {
        state.transactions.filter { $0.kind == .income }.reduce(0) { $0 + $1.amount }
    }

    func category(for id: UUID?) -> Category? {
        guard let id = id else { return nil }
        return state.categories.first { $0.id == id }
    }

    func subcategory(categoryId: UUID?, subId: UUID?) -> Subcategory? {
        guard let c = category(for: categoryId), let sid = subId else { return nil }
        return c.subcategories.first { $0.id == sid }
    }

    func expensesByCategory(month: Date? = nil) -> [(Category, Double)] {
        let cal = Calendar.current
        let txs = state.transactions.filter { t in
            guard t.kind == .expense else { return false }
            if let m = month {
                return cal.isDate(t.date, equalTo: m, toGranularity: .month)
            }
            return true
        }
        var result: [(Category, Double)] = []
        for c in state.categories {
            let sum = txs.filter { $0.categoryId == c.id }.reduce(0) { $0 + $1.amount }
            if sum > 0 { result.append((c, sum)) }
        }
        return result.sorted { $0.1 > $1.1 }
    }

    func monthlySpent(categoryId: UUID, month: Date = Date()) -> Double {
        let cal = Calendar.current
        return state.transactions
            .filter { $0.kind == .expense && $0.categoryId == categoryId && cal.isDate($0.date, equalTo: month, toGranularity: .month) }
            .reduce(0) { $0 + $1.amount }
    }

    // MARK: - Mutations

    func completeOnboarding(balance: Double) {
        state.initialBalance = balance
        state.isOnboarded = true
    }

    func addTransaction(_ t: Transaction) {
        state.transactions.insert(t, at: 0)
    }

    func updateTransaction(_ t: Transaction) {
        if let idx = state.transactions.firstIndex(where: { $0.id == t.id }) {
            state.transactions[idx] = t
        }
    }

    func deleteTransaction(id: UUID) {
        state.transactions.removeAll { $0.id == id }
    }

    func setBudget(categoryId: UUID, limit: Double) {
        if let idx = state.budgets.firstIndex(where: { $0.categoryId == categoryId }) {
            state.budgets[idx].monthlyLimit = limit
        } else {
            state.budgets.append(CategoryBudget(categoryId: categoryId, monthlyLimit: limit))
        }
    }

    func addCategory(_ c: Category) {
        state.categories.append(c)
    }

    func updateCategory(_ c: Category) {
        if let idx = state.categories.firstIndex(where: { $0.id == c.id }) {
            state.categories[idx] = c
        }
    }

    func deleteCategory(id: UUID) {
        state.categories.removeAll { $0.id == id }
        // Ги задржуваме трансакциите но им бришиме категорија
        for i in state.transactions.indices where state.transactions[i].categoryId == id {
            state.transactions[i].categoryId = nil
            state.transactions[i].subcategoryId = nil
        }
    }

    func addGoal(_ g: SavingsGoal) { state.savingsGoals.append(g) }
    func updateGoal(_ g: SavingsGoal) {
        if let i = state.savingsGoals.firstIndex(where: { $0.id == g.id }) {
            state.savingsGoals[i] = g
        }
    }
    func deleteGoal(id: UUID) { state.savingsGoals.removeAll { $0.id == id } }

    // MARK: - Persistence

    private func save() {
        do {
            let data = try JSONEncoder().encode(state)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Save error:", error)
        }
    }
}
