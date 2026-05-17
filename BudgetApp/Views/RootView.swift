import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            OverviewView()
                .tabItem { Label("Преглед", systemImage: "chart.pie.fill") }

            HistoryView()
                .tabItem { Label("Историја", systemImage: "list.bullet.rectangle") }

            AddTransactionView()
                .tabItem { Label("Внеси", systemImage: "plus.circle.fill") }

            BudgetView()
                .tabItem { Label("Буџет", systemImage: "target") }

            SavingsView()
                .tabItem { Label("Заштеда", systemImage: "banknote") }

            SettingsView()
                .tabItem { Label("Сетинзи", systemImage: "gearshape.fill") }
        }
    }
}

// MARK: - Helpers

struct AmountFormatter {
    static func format(_ value: Double, currency: String = "МКД") -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        f.groupingSeparator = "."
        f.decimalSeparator = ","
        return (f.string(from: NSNumber(value: value)) ?? "\(value)") + " " + currency
    }
}
