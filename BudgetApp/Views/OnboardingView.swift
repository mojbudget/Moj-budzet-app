import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    @State private var balanceText: String = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "banknote.fill")
                .font(.system(size: 72))
                .foregroundStyle(.green)

            Text("Добредојде!")
                .font(.largeTitle.bold())

            Text("Внеси ја твојата почетна сума за да започнеме.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            HStack {
                TextField("0", text: $balanceText)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.trailing)
                Text("МКД")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)

            Spacer()

            Button {
                let value = Double(balanceText.replacingOccurrences(of: ",", with: ".")) ?? 0
                store.completeOnboarding(balance: value)
            } label: {
                Text("Продолжи")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
    }
}
