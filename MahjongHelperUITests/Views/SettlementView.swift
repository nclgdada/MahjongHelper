import SwiftUI

struct SettlementView: View {
    let game: Game
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var settlementType: SettlementType = .ron
    @State private var selectedWinner: UUID?
    @State private var selectedLoser: UUID?
    @State private var selectedHan = 1
    @State private var selectedFu = 30
    @State private var usePreset = true
    @State private var selectedPresetIndex = 0

    enum SettlementType {
        case ron, tsumo
    }

    var body: some View {
        NavigationView {
            Form {
                // 结算类型
                Section {
                    Picker("结算类型", selection: $settlementType) {
                        Text("荣和").tag(SettlementType.ron)
                        Text("自摸").tag(SettlementType.tsumo)
                    }
                    .pickerStyle(.segmented)
                }

                // 选择胡牌者
                Section("胡牌者") {
                    ForEach(game.players) { player in
                        Button(action: {
                            selectedWinner = player.id
                        }) {
                            HStack {
                                Text("\(player.wind.displayName) - \(player.name)")
                                Spacer()
                                if selectedWinner == player.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .foregroundColor(.primary)
                    }
                }

                // 选择放铳者（仅荣和）
                if settlementType == .ron {
                    Section("放铳者") {
                        ForEach(game.players.filter { $0.id != selectedWinner }) { player in
                            Button(action: {
                                selectedLoser = player.id
                            }) {
                                HStack {
                                    Text("\(player.wind.displayName) - \(player.name)")
                                    Spacer()
                                    if selectedLoser == player.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.red)
                                    }
                                }
                            }
                            .foregroundColor(.primary)
                        }
                    }
                }

                // 番符选择
                Section {
                    Toggle("使用预设组合", isOn: $usePreset)

                    if usePreset {
                        Picker("番符组合", selection: $selectedPresetIndex) {
                            ForEach(MahjongCalculator.commonHanFu.indices, id: \.self) { index in
                                let combo = MahjongCalculator.commonHanFu[index]
                                Text(combo.description).tag(index)
                            }
                        }
                    } else {
                        Picker("番数", selection: $selectedHan) {
                            ForEach(1...13, id: \.self) { han in
                                Text("\(han)番").tag(han)
                            }
                        }

                        Picker("符数", selection: $selectedFu) {
                            ForEach([20, 25, 30, 40, 50, 60, 70, 80, 90, 100, 110], id: \.self) { fu in
                                Text("\(fu)符").tag(fu)
                            }
                        }
                    }
                }

                // 点数预览
                if let winner = game.players.first(where: { $0.id == selectedWinner }) {
                    Section("点数预览") {
                        let (han, fu) = getCurrentHanFu()
                        let points = MahjongCalculator.calculatePoints(
                            han: han,
                            fu: fu,
                            isDealer: winner.wind == .east,
                            isTsumo: settlementType == .tsumo
                        )

                        HStack {
                            Text(settlementType == .tsumo ? "总计得点" : "放铳支付")
                            Spacer()
                            Text("\(points)")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }

                        if settlementType == .tsumo {
                            let basePoints = fu * Int(pow(2.0, Double(2 + han)))
                            if winner.wind == .east {
                                let perPlayer = ((basePoints * 2 + 99) / 100) * 100
                                Text("各家支付: \(perPlayer)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else {
                                let dealerPay = ((basePoints * 2 + 99) / 100) * 100
                                let otherPay = ((basePoints + 99) / 100) * 100
                                VStack(alignment: .leading) {
                                    Text("庄家支付: \(dealerPay)")
                                    Text("闲家支付: \(otherPay)")
                                }
                                .font(.caption)
                                .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("结算")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("确认") {
                        confirmSettlement()
                    }
                    .disabled(!canConfirm)
                }
            }
        }
    }

    private var canConfirm: Bool {
        guard selectedWinner != nil else { return false }
        if settlementType == .ron {
            return selectedLoser != nil
        }
        return true
    }

    private func getCurrentHanFu() -> (han: Int, fu: Int) {
        if usePreset {
            let combo = MahjongCalculator.commonHanFu[selectedPresetIndex]
            return (combo.han, combo.fu)
        } else {
            return (selectedHan, selectedFu)
        }
    }

    private func confirmSettlement() {
        guard let winnerId = selectedWinner,
              let winner = game.players.first(where: { $0.id == winnerId }) else {
            return
        }

        let (han, fu) = getCurrentHanFu()
        let description = usePreset ? MahjongCalculator.commonHanFu[selectedPresetIndex].description : "\(han)番\(fu)符"

        if settlementType == .ron {
            guard let loserId = selectedLoser,
                  let loser = game.players.first(where: { $0.id == loserId }) else {
                return
            }
            viewModel.recordRon(winner: winner, loser: loser, han: han, fu: fu, description: description)
        } else {
            viewModel.recordTsumo(winner: winner, han: han, fu: fu, description: description)
        }

        dismiss()
    }
}

struct SettlementView_Previews: PreviewProvider {
    static var previews: some View {
        let players = [
            Player(name: "东家", wind: .east, score: 25000),
            Player(name: "南家", wind: .south, score: 25000),
            Player(name: "西家", wind: .west, score: 25000),
            Player(name: "北家", wind: .north, score: 25000)
        ]
        let game = Game(gameType: .hanchan, players: players)

        SettlementView(game: game, viewModel: GameViewModel())
    }
}
