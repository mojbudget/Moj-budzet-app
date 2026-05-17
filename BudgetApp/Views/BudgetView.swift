import SwiftUI

struct BudgetView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.state.categories) { c in
                        BudgetRow(category: c)
                    }
                } header: {
                    Text("Месечни лимити по категорија")
                } footer: {
                    Text("Постави лимит за секоја категорија. Ќе добиеш предупредување кога ќе се приближиш до лимитот.")
                }
            }
            .navigationTitle("Буџет")
        }
    }
}

private struct BudgetRow: View {
    @EnvironmentObject var store: AppStore
    let category: Category
    @State private var text: String = ""
    @FocusState private var focused: Bool

    var limit: Double {
        store.state.budgets.first { $0.categoryId == category.id }?.monthlyLimit ?? 0
    }
    var spent: Double {
        store.monthlySpent(categoryId: category.id)
    }
    var progress: Double { limit > 0 ? min(1, spent / limit) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: category.iconName).foregroundStyle(category.color)
                Text(category.name).font(.headline)
                Spacer()
                Text(AmountFormatter.format(spent) + " / " + (limit > 0 ? AmountFormatter.format(limit) : "—"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: progress)
                .tint(progress >= 1 ? .red : (progress > 0.8 ? .orange : category.color))

            HStack {
                TextField("Месечен лимит", text: $text)
                    .keyboardType(.decimalPad)
                    .focused($focused)
                    .textFieldStyle(.roundedBorder)
                Button("Постави") {
                    let v = Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0
                    store.setBudget(categoryId: category.id, limit: v)
                    focused = false
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(.vertical, 6)
        .onAppear {
            if limit > 0 { text = String(format: "%.0f", limit) }
        }
    }
}
