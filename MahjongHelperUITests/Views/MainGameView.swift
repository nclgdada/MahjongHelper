import SwiftUI

struct MainGameView: View {
    @StateObject private var viewModel = GameViewModel()
    @State private var showingNewGameSheet = false
    @State private var showingSettlement = false
    @State private var showingHistory = false
    @State private var showingPlayerAdjustment = false
    @State private var selectedPlayer: Player?

    var body: some View {
        NavigationView {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                if let game = viewModel.currentGame {
                    VStack(spacing: 16) {
                        // 对局信息
                        gameInfoSection(game: game)

                        // 玩家分数网格
                        playersGrid(game: game)

                        Spacer()

                        // 操作按钮
                        actionButtons
                    }
                    .padding()
                } else {
                    // 无对局时显示
                    emptyStateView
                }
            }
            .navigationTitle("麻将助手")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showingHistory = true }) {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    if viewModel.currentGame != nil {
                        Button("结束对局", role: .destructive) {
                            showEndGameAlert()
                        }
                    }
                }
            }
            .sheet(isPresented: $showingNewGameSheet) {
                NewGameSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showingSettlement) {
                if let game = viewModel.currentGame {
                    SettlementView(game: game, viewModel: viewModel)
                }
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingPlayerAdjustment) {
                if let player = selectedPlayer {
                    PlayerAdjustmentSheet(player: player, viewModel: viewModel)
                }
            }
        }
    }

    // MARK: - Components

    private func gameInfoSection(game: Game) -> some View {
        VStack(spacing: 8) {
            Text(game.gameType.rawValue)
                .font(.headline)

            HStack {
                Text("第 \(game.currentRoundNumber) 局")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                if !game.rounds.isEmpty {
                    Button(action: {
                        viewModel.undoLastRound()
                    }) {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(uiColor: .systemBackground))
        )
    }

    private func playersGrid(game: Game) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(game.players) { player in
                PlayerScoreView(
                    player: player,
                    isDealer: player.wind == .east,
                    onTap: {
                        selectedPlayer = player
                        showingPlayerAdjustment = true
                    }
                )
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button(action: { showingSettlement = true }) {
                HStack {
                    Image(systemName: "creditcard.fill")
                    Text("结算")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
            }

            Button(action: { viewModel.recordDraw() }) {
                HStack {
                    Image(systemName: "equal.circle.fill")
                    Text("流局")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.gray)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "suit.club.fill")
                .font(.system(size: 80))
                .foregroundColor(.gray)

            Text("开始新对局")
                .font(.title2)
                .fontWeight(.semibold)

            Button(action: { showingNewGameSheet = true }) {
                Text("开始")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(width: 200, height: 50)
                    .background(Color.blue)
                    .cornerRadius(25)
            }
        }
    }

    // MARK: - Helper Methods

    private func showEndGameAlert() {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootViewController = window.rootViewController else {
            return
        }

        let alert = UIAlertController(
            title: "结束对局",
            message: "确定要结束当前对局吗？对局记录将保存到历史。",
            preferredStyle: .alert
        )

        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "结束", style: .destructive) { _ in
            viewModel.endGame()
        })

        rootViewController.present(alert, animated: true)
    }
}

// MARK: - New Game Sheet

struct NewGameSheet: View {
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var gameType: GameType = .hanchan
    @State private var playerNames = ["东家", "南家", "西家", "北家"]

    var body: some View {
        NavigationView {
            Form {
                Section("对局类型") {
                    Picker("类型", selection: $gameType) {
                        Text("东风战").tag(GameType.tonpuu)
                        Text("半庄战").tag(GameType.hanchan)
                    }
                    .pickerStyle(.segmented)
                }

                Section("玩家名称") {
                    ForEach(0..<4) { index in
                        TextField(Wind.allCases[index].displayName, text: $playerNames[index])
                    }
                }
            }
            .navigationTitle("新对局")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("开始") {
                        viewModel.startNewGame(gameType: gameType, playerNames: playerNames)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Player Adjustment Sheet

struct PlayerAdjustmentSheet: View {
    let player: Player
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var adjustmentAmount = ""
    @State private var selectedPreset: Int?

    let presets = [100, 300, 500, 1000, 3000, 5000]

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // 当前点数
                VStack {
                    Text(player.name)
                        .font(.title2)
                        .fontWeight(.semibold)

                    Text("\(player.score)")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                }
                .padding()

                // 预设按钮
                Text("快捷调整")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(presets, id: \.self) { amount in
                        Button(action: {
                            applyAdjustment(amount: amount)
                        }) {
                            Text("+\(amount)")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.green.opacity(0.2))
                                .foregroundColor(.green)
                                .cornerRadius(8)
                        }
                    }

                    ForEach(presets, id: \.self) { amount in
                        Button(action: {
                            applyAdjustment(amount: -amount)
                        }) {
                            Text("-\(amount)")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red.opacity(0.2))
                                .foregroundColor(.red)
                                .cornerRadius(8)
                        }
                    }
                }
                .padding(.horizontal)

                // 自定义输入
                VStack(alignment: .leading, spacing: 8) {
                    Text("自定义调整")
                        .font(.headline)

                    HStack {
                        TextField("输入点数", text: $adjustmentAmount)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)

                        Button(action: {
                            if let amount = Int(adjustmentAmount) {
                                applyAdjustment(amount: amount)
                            }
                        }) {
                            Text("增加")
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                        .disabled(adjustmentAmount.isEmpty)

                        Button(action: {
                            if let amount = Int(adjustmentAmount) {
                                applyAdjustment(amount: -amount)
                            }
                        }) {
                            Text("减少")
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(8)
                        }
                        .disabled(adjustmentAmount.isEmpty)
                    }
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .navigationTitle("调整点数")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func applyAdjustment(amount: Int) {
        viewModel.adjustScore(
            playerId: player.id,
            amount: amount,
            description: "\(player.name) 手动调整 \(amount > 0 ? "+" : "")\(amount)"
        )
        dismiss()
    }
}

struct MainGameView_Previews: PreviewProvider {
    static var previews: some View {
        MainGameView()
    }
}
