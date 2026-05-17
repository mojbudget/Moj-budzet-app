import SwiftUI
import Charts

struct OverviewView: View {
    @EnvironmentObject var store: AppStore
    @State private var selectedMonth: Date = Date()

    var data: [(Category, Double)] {
        store.expensesByCategory(month: selectedMonth)
    }

    var totalMonth: Double { data.reduce(0) { $0 + $1.1 } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    balanceCard

                    monthPicker

                    if data.isEmpty {
                        ContentUnavailableView(
                            "Нема трошоци",
                            systemImage: "chart.pie",
                            description: Text("Внеси трансакција за да го видиш прегледот.")
                        )
                        .padding(.top, 40)
                    } else {
                        donutChart
                        legend
                    }
                }
                .padding()
            }
            .navigationTitle("Моментална ситуација")
            .background(Color(.systemGroupedBackground))
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Тековна состојба")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(AmountFormatter.format(store.currentBalance, currency: store.state.currency))
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .foregroundStyle(store.currentBalance >= 0 ? Color.primary : Color.red)
            HStack(spacing: 16) {
                Label(AmountFormatter.format(store.totalIncome), systemImage: "arrow.down.circle.fill")
                    .foregroundStyle(.green)
                Label(AmountFormatter.format(store.totalExpenses), systemImage: "arrow.up.circle.fill")
                    .foregroundStyle(.red)
            }
            .font(.footnote)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    private var monthPicker: some View {
        HStack {
            Button { shift(-1) } label: { Image(systemName: "chevron.left") }
            Spacer()
            Text(selectedMonth.formatted(.dateTime.month(.wide).year()))
                .font(.headline)
            Spacer()
            Button { shift(1) } label: { Image(systemName: "chevron.right") }
        }
        .padding(.horizontal)
    }

    private func shift(_ delta: Int) {
        if let d = Calendar.current.date(byAdding: .month, value: delta, to: selectedMonth) {
            selectedMonth = d
        }
    }

    private var donutChart: some View {
        Chart {
            ForEach(data, id: \.0.id) { item in
                SectorMark(
                    angle: .value("Сума", item.1),
                    innerRadius: .ratio(0.6),
                    angularInset: 2
                )
                .foregroundStyle(item.0.color)
                .cornerRadius(4)
            }
        }
        .frame(height: 260)
        .overlay {
            VStack {
                Text("Потрошено")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(AmountFormatter.format(totalMonth))
                    .font(.title3.bold())
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    private var legend: some View {
        VStack(spacing: 10) {
            ForEach(data, id: \.0.id) { item in
                HStack {
                    Circle().fill(item.0.color).frame(width: 12, height: 12)
                    Image(systemName: item.0.iconName)
                        .foregroundStyle(item.0.color)
                    Text(item.0.name)
                    Spacer()
                    Text(AmountFormatter.format(item.1))
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.0f%%", totalMonth > 0 ? item.1 / totalMonth * 100 : 0))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 40, alignment: .trailing)
                }
                .padding(.vertical, 6)
                Divider()
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}
