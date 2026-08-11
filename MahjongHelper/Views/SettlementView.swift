import SwiftUI

// MARK: - 荣和结算界面

struct RonSettlementView: View {
    let game: Game
    @ObservedObject var viewModel: GameViewModel
    let preselectedWinner: Player
    @Environment(\.dismiss) private var dismiss

    @State private var selectedLoser: UUID?
    @State private var selectedHan = 1
    @State private var selectedFu = 30

    var body: some View {
        NavigationView {
            Form {
                // 胡牌者
                Section("胡牌者") {
                    HStack {
                        Text("\(preselectedWinner.wind.displayName) - \(preselectedWinner.name)")
                            .fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.blue)
                    }
                }

                // 选择放铳者
                Section("放铳者") {
                    ForEach(game.players.filter { $0.id != preselectedWinner.id }) { player in
                        Button(action: {
                            selectedLoser = player.id
                        }) {
                            HStack {
                                Text("\(player.wind.displayName) - \(player.name)")
                                Spacer()
                                if selectedLoser == player.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .foregroundColor(.primary)
                    }
                }

                // 番数和符数选择
                Section {
                    HStack(spacing: 20) {
                        // 番数
                        VStack {
                            Text("番数")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("番数", selection: $selectedHan) {
                                ForEach(1..<14) { han in
                                    Text("\(han)番").tag(han)
                                }
                                Text("两倍役满").tag(16)
                                Text("三倍役满").tag(20)
                                Text("四倍役满").tag(26)
                            }
                            .pickerStyle(.wheel)
                        }

                        // 符数（5番以上不显示）
                        if selectedHan < 5 {
                            VStack {
                                Text("符数")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("符数", selection: $selectedFu) {
                                    Text("25符").tag(25)
                                    ForEach([30, 40, 50, 60, 70, 80, 90, 100, 110], id: \.self) { fu in
                                        Text("\(fu)符").tag(fu)
                                    }
                                }
                                .pickerStyle(.wheel)
                            }
                        }
                    }
                } header: {
                    Text("点数")
                }

                // 点数预览
                Section("点数预览") {
                    let winnerIsDealer = game.players[game.currentDealer].id == preselectedWinner.id
                    let points = MahjongCalculator.calculatePoints(
                        han: selectedHan,
                        fu: selectedFu,
                        isDealer: winnerIsDealer,
                        isTsumo: false,
                        kiriage: game.kiriage
                    )

                    HStack {
                        Text("放铳支付")
                        Spacer()
                        Text("\(points)")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                    }

                    if game.honbaCount > 0 {
                        let honba = game.honbaCount * 300
                        Text("本场加算: +\(honba)")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }

                    if game.riichiSticks > 0 {
                        Text("立直棒: +\(game.riichiSticks * 1000)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("荣和")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("确认") {
                        confirmSettlement()
                    }
                    .disabled(selectedLoser == nil)
                }
            }
        }
    }

    private func confirmSettlement() {
        guard let loserId = selectedLoser,
              let loser = game.players.first(where: { $0.id == loserId }) else {
            return
        }

        let description = selectedHan >= 5 ? "\(selectedHan)番" : "\(selectedHan)番\(selectedFu)符"
        viewModel.recordRon(winner: preselectedWinner, loser: loser, han: selectedHan, fu: selectedFu, description: description)
        dismiss()
    }
}

// MARK: - 自摸结算界面

struct TsumoSettlementView: View {
    let game: Game
    @ObservedObject var viewModel: GameViewModel
    let preselectedWinner: Player
    @Environment(\.dismiss) private var dismiss

    @State private var selectedHan = 1
    @State private var selectedFu = 20

    var body: some View {
        NavigationView {
            Form {
                // 胡牌者
                Section("胡牌者") {
                    HStack {
                        Text("\(preselectedWinner.wind.displayName) - \(preselectedWinner.name)")
                            .fontWeight(.semibold)
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }

                // 番数和符数选择
                Section {
                    HStack(spacing: 20) {
                        // 番数
                        VStack {
                            Text("番数")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("番数", selection: $selectedHan) {
                                ForEach(1..<14) { han in
                                    Text("\(han)番").tag(han)
                                }
                                Text("两倍役满").tag(16)
                                Text("三倍役满").tag(20)
                                Text("四倍役满").tag(26)
                            }
                            .pickerStyle(.wheel)
                        }

                        // 符数（5番以上不显示）
                        if selectedHan < 5 {
                            VStack {
                                Text("符数")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Picker("符数", selection: $selectedFu) {
                                    Text("20符").tag(20)
                                    Text("25符").tag(25)
                                    ForEach([30, 40, 50, 60, 70, 80, 90, 100, 110], id: \.self) { fu in
                                        Text("\(fu)符").tag(fu)
                                    }
                                }
                                .pickerStyle(.wheel)
                            }
                        }
                    }
                } header: {
                    Text("点数")
                }

                // 点数预览
                Section("点数预览") {
                    let winnerIsDealer = game.players[game.currentDealer].id == preselectedWinner.id
                    let totalPoints = MahjongCalculator.calculatePoints(
                        han: selectedHan,
                        fu: selectedFu,
                        isDealer: winnerIsDealer,
                        isTsumo: true,
                        kiriage: game.kiriage
                    )

                    HStack {
                        Text("总计得点")
                        Spacer()
                        Text("\(totalPoints)")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(.green)
                    }

                    if game.honbaCount > 0 {
                        let honba = game.honbaCount * 300
                        Text("本场加算: +\(honba)")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }

                    if game.riichiSticks > 0 {
                        Text("立直棒: +\(game.riichiSticks * 1000)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("自摸")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("确认") {
                        confirmSettlement()
                    }
                }
            }
        }
    }

    private func confirmSettlement() {
        let description = selectedHan >= 5 ? "\(selectedHan)番" : "\(selectedHan)番\(selectedFu)符"
        viewModel.recordTsumo(winner: preselectedWinner, han: selectedHan, fu: selectedFu, description: description)
        dismiss()
    }
}
