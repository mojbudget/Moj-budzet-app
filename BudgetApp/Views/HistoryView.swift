import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: Transaction?
    @State private var search: String = ""

    var filtered: [Transaction] {
        if search.isEmpty { return store.state.transactions }
        return store.state.transactions.filter {
            $0.merchant.localizedCaseInsensitiveContains(search) ||
            $0.note.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filtered.isEmpty {
                    ContentUnavailableView("Нема трансакции", systemImage: "list.bullet.rectangle")
                } else {
                    ForEach(filtered) { t in
                        Button { editing = t } label: { row(t) }
                            .buttonStyle(.plain)
                    }
                    .onDelete { idx in
                        idx.map { filtered[$0].id }.forEach(store.deleteTransaction)
                    }
                }
            }
            .searchable(text: $search, prompt: "Барај продавач...")
            .navigationTitle("Историја")
            .sheet(item: $editing) { t in
                TransactionEditorView(transaction: t)
            }
        }
    }

    @ViewBuilder
    private func row(_ t: Transaction) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill((store.category(for: t.categoryId)?.color ?? .gray).opacity(0.25))
                    .frame(width: 42, height: 42)
                Image(systemName: store.category(for: t.categoryId)?.iconName ?? "questionmark")
                    .foregroundStyle(store.category(for: t.categoryId)?.color ?? .gray)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(t.merchant).font(.headline)
                HStack(spacing: 6) {
                    if let c = store.category(for: t.categoryId) {
                        Text(c.name).font(.caption).foregroundStyle(.secondary)
                    }
                    if let s = store.subcategory(categoryId: t.categoryId, subId: t.subcategoryId) {
                        Text("· \(s.name)").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(t.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            VStack(alignment: .trailing) {
                Text((t.kind == .expense ? "-" : "+") + AmountFormatter.format(t.amount, currency: store.state.currency))
                    .font(.headline)
                    .foregroundStyle(t.kind == .expense ? .red : .green)
                Text(t.source).font(.caption2).foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Editor

struct TransactionEditorView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State var transaction: Transaction

    var body: some View {
        NavigationStack {
            Form {
                Section("Основно") {
                    TextField("Продавач", text: $transaction.merchant)
                    HStack {
                        Text("Сума")
                        Spacer()
                        TextField("0", value: $transaction.amount, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                        Text(store.state.currency).foregroundStyle(.secondary)
                    }
                    Picker("Тип", selection: $transaction.kind) {
                        ForEach(TransactionKind.allCases, id: \.self) { k in
                            Text(k.rawValue).tag(k)
                        }
                    }
                    DatePicker("Датум", selection: $transaction.date)
                }

                Section("Категорија") {
                    Picker("Категорија", selection: $transaction.categoryId) {
                        Text("Без").tag(UUID?.none)
                        ForEach(store.state.categories) { c in
                            Text(c.name).tag(Optional(c.id))
                        }
                    }
                    if let c = store.category(for: transaction.categoryId) {
                        Picker("Поткатегорија", selection: $transaction.subcategoryId) {
                            Text("Без").tag(UUID?.none)
                            ForEach(c.subcategories) { s in
                                Text(s.name).tag(Optional(s.id))
                            }
                        }
                    }
                }

                Section("Забелешка") {
                    TextField("Опционално", text: $transaction.note, axis: .vertical)
                }

                Section {
                    Button(role: .destructive) {
                        store.deleteTransaction(id: transaction.id)
                        dismiss()
                    } label: {
                        Label("Избриши трансакција", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Измени")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зачувај") {
                        store.updateTransaction(transaction)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Откажи") { dismiss() }
                }
            }
        }
    }
}
