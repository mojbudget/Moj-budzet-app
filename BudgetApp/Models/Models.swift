import Foundation
import SwiftUI

// MARK: - Category

struct Subcategory: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var keywords: [String] = []
}

struct Category: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var colorHex: String
    var iconName: String
    var subcategories: [Subcategory] = []

    var color: Color { Color(hex: colorHex) ?? .gray }

    static let defaults: [Category] = [
        Category(
            name: "Потреби",
            colorHex: "#4CAF50",
            iconName: "cart.fill",
            subcategories: [
                Subcategory(name: "Храна и пијалоци", keywords: ["маркет", "market", "vero", "tinex", "ramstor", "kam", "леб", "млеко", "пекара", "продавница"]),
                Subcategory(name: "Сметки", keywords: ["евн", "евн хоме", "вода", "струја", "парно", "топлина", "интернет", "телеком", "а1", "macedonia", "комуналии"]),
                Subcategory(name: "Здравје", keywords: ["аптека", "apteka", "болница", "лекар", "клиника", "ординација", "стоматолог"])
            ]
        ),
        Category(
            name: "Желби",
            colorHex: "#FF9800",
            iconName: "heart.fill",
            subcategories: [
                Subcategory(name: "Шопинг", keywords: ["zara", "h&m", "mall", "tc", "обувки", "облека", "sinsay", "lc waikiki"]),
                Subcategory(name: "Ресторани", keywords: ["restoran", "ресторан", "кафе", "cafe", "bar", "pizza", "пица", "burger", "kfc", "mcdonald"])
            ]
        ),
        Category(
            name: "Инвестиции",
            colorHex: "#2196F3",
            iconName: "chart.line.uptrend.xyaxis",
            subcategories: [
                Subcategory(name: "Акции", keywords: ["berza", "stocks", "etf"]),
                Subcategory(name: "Крипто", keywords: ["crypto", "btc", "bitcoin", "binance"])
            ]
        ),
        Category(
            name: "Итни случаи",
            colorHex: "#F44336",
            iconName: "exclamationmark.triangle.fill",
            subcategories: [
                Subcategory(name: "Непредвидени", keywords: ["поправка", "сервис", "итно"])
            ]
        )
    ]
}

// MARK: - Transaction

enum TransactionKind: String, Codable, CaseIterable {
    case expense = "Трошок"
    case income = "Приход"
}

struct Transaction: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    var merchant: String
    var amount: Double
    var kind: TransactionKind = .expense
    var categoryId: UUID?
    var subcategoryId: UUID?
    var note: String = ""
    var source: String = "Рачно" // Рачно / QR / Банка
}

// MARK: - Budget

struct CategoryBudget: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var categoryId: UUID
    var monthlyLimit: Double
}

// MARK: - Savings Goal

struct SavingsGoal: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var targetAmount: Double
    var currentAmount: Double
    var deadline: Date?
    var colorHex: String = "#00BCD4"

    var progress: Double {
        guard targetAmount > 0 else { return 0 }
        return min(1.0, currentAmount / targetAmount)
    }
}

// MARK: - Persisted State

struct PersistedState: Codable {
    var isOnboarded: Bool = false
    var initialBalance: Double = 0
    var categories: [Category] = Category.defaults
    var transactions: [Transaction] = []
    var budgets: [CategoryBudget] = []
    var savingsGoals: [SavingsGoal] = []
    var currency: String = "МКД"
}

// MARK: - Color helper

extension Color {
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt64(s, radix: 16) else { return nil }
        let r = Double((v >> 16) & 0xFF) / 255.0
        let g = Double((v >> 8) & 0xFF) / 255.0
        let b = Double(v & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
