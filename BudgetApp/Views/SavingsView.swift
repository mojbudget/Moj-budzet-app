import SwiftUI

struct SavingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false
    @State private var editing: SavingsGoal?

    var body: some View {
        NavigationStack {
            List {
                if store.state.savingsGoals.isEmpty {
                    ContentUnavailableView(
                        "Нема цели за заштеда",
                        systemImage: "banknote",
                        description: Text("Додај нова цел за да почнеш да штедиш.")
                    )
                }
                ForEach(store.state.savingsGoals) { g in
                    Button { editing = g } label: { GoalRow(goal: g) }
                        .buttonStyle(.plain)
                }
                .onDelete { idx in
                    idx.map { store.state.savingsGoals[$0].id }.forEach(store.deleteGoal)
                }
            }
            .navigationTitle("Заштеда")
            .toolbar {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $showAdd) { GoalEditor(goal: SavingsGoal(name: "", targetAmount: 0, currentAmount: 0)) }
            .sheet(item: $editing) { GoalEditor(goal: $0) }
        }
    }
}

private struct GoalRow: View {
    let goal: SavingsGoal
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(goal.name).font(.headline)
                Spacer()
                Text("\(Int(goal.progress * 100))%")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(hex: goal.colorHex) ?? .teal)
            }
            ProgressView(value: goal.progress)
                .tint(Color(hex: goal.colorHex) ?? .teal)
            HStack {
                Text(AmountFormatter.format(goal.currentAmount))
                Spacer()
                Text("од " + AmountFormatter.format(goal.targetAmount))
                    .foregroundStyle(.secondary)
            }
            .font(.caption)
            if let d = goal.deadline {
                Text("Рок: " + d.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 6)
    }
}

private struct GoalEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State var goal: SavingsGoal
    @State private var useDeadline: Bool = false

    var isNew: Bool { !store.state.savingsGoals.contains(where: { $0.id == goal.id }) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Детали") {
                    TextField("Име (на пр. Одмор)", text: $goal.name)
                    HStack {
                        Text("Цел")
                        Spacer()
                        TextField("0", value: $goal.targetAmount, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Тековно заштедено")
                        Spacer()
                        TextField("0", value: $goal.currentAmount, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                Section("Рок") {
                    Toggle("Постави рок", isOn: $useDeadline)
                    if useDeadline {
                        DatePicker("Рок", selection: Binding(
                            get: { goal.deadline ?? Date() },
                            set: { goal.deadline = $0 }
                        ), displayedComponents: .date)
                    }
                }
                if !isNew {
                    Section {
                        Button(role: .destructive) {
                            store.deleteGoal(id: goal.id)
                            dismiss()
                        } label: { Label("Избриши", systemImage: "trash") }
                    }
                }
            }
            .navigationTitle(isNew ? "Нова цел" : "Измени")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зачувај") {
                        if !useDeadline { goal.deadline = nil }
                        if isNew { store.addGoal(goal) } else { store.updateGoal(goal) }
                        dismiss()
                    }
                    .disabled(goal.name.isEmpty || goal.targetAmount <= 0)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Откажи") { dismiss() }
                }
            }
            .onAppear { useDeadline = goal.deadline != nil }
        }
    }
}
