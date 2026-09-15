import SwiftUI

struct MainGameView: View {
    @StateObject private var viewModel = GameViewModel()
    @State private var showingNewGameSheet = false
    @State private var showingRonSettlement = false
    @State private var showingTsumoSettlement = false
    @State private var showingHistory = false
    @State private var showingPlayerAdjustment = false
    @State private var showingDrawSheet = false
    @State private var showingGameResult = false
    @State private var selectedPlayer: Player?
    @State private var showingActionButtons = false
    @State private var showingGameEndAlert = false

    var body: some View {
        NavigationView {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()

                if let game = viewModel.currentGame {
                    VStack(spacing: 12) {
                        mahjongTableLayout(game: game)
                        Spacer()
                    }
                    .padding()
                    .onChange(of: game.isFinished) { _, isFinished in
                        if isFinished {
                            showingGameEndAlert = true
                        }
                    }
                } else {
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
                        Menu {
                            Button(action: {
                                viewModel.undoLastRound()
                            }) {
                                Label("撤销上一局", systemImage: "arrow.uturn.backward")
                            }
                            .disabled(viewModel.currentGame?.rounds.isEmpty ?? true)

                            Button("结束对局", role: .destructive) {
                                showEndGameAlert()
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingNewGameSheet) {
                NewGameSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showingRonSettlement) {
                if let game = viewModel.currentGame, let player = selectedPlayer {
                    RonSettlementView(game: game, viewModel: viewModel, preselectedWinner: player)
                }
            }
            .sheet(isPresented: $showingTsumoSettlement) {
                if let game = viewModel.currentGame, let player = selectedPlayer {
                    TsumoSettlementView(game: game, viewModel: viewModel, preselectedWinner: player)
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
            .sheet(isPresented: $showingDrawSheet) {
                if let game = viewModel.currentGame {
                    DrawSheet(game: game, viewModel: viewModel)
                }
            }
            .sheet(isPresented: $showingGameResult) {
                if let game = viewModel.currentGame {
                    GameResultView(game: game, viewModel: viewModel)
                }
            }
            .alert("对局结束", isPresented: $showingGameEndAlert) {
                Button("查看结果") {
                    showingGameResult = true
                }
                Button("返回") {
                    viewModel.endGame()
                }
            } message: {
                if let game = viewModel.currentGame {
                    let sortedPlayers = game.players.sorted { $0.score > $1.score }
                    let winner = sortedPlayers.first!
                    Text("对局结束！\n第一名：\(winner.name) (\(winner.score)点)")
                }
            }
        }
    }

    // MARK: - Mahjong Table Layout

    private func mahjongTableLayout(game: Game) -> some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let cardWidth = width * 0.42
            let cardHeight: CGFloat = 100

            ZStack {
                // 中央区域 - 显示局数、本场、供托
                VStack(spacing: 8) {
                    Text(game.roundDisplayName)
                        .font(.system(size: 18, weight: .bold))

                    HStack(spacing: 16) {
                        // 本场
                        if game.honbaCount > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "circle.fill")
                                    .font(.system(size: 8))
                                    .foregroundColor(.orange)
                                Text("\(game.honbaCount)")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }

                        // 供托（立直棒）
                        if game.riichiSticks > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "rectangle.fill")
                                    .font(.system(size: 6))
                                    .foregroundColor(.red)
                                Text("\(game.riichiSticks)")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    .font(.caption)

                    // 流局按钮
                    Button(action: {
                        showingDrawSheet = true
                    }) {
                        Text("流局")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Color.gray.opacity(0.2))
                            .foregroundColor(.secondary)
                            .cornerRadius(6)
                    }
                }
                .frame(width: 120, height: 100)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(uiColor: .systemBackground))
                        .shadow(color: .black.opacity(0.1), radius: 4)
                )

                // 上方（对家）
                playerCard(game: game, index: 2, cardWidth: cardWidth, cardHeight: cardHeight)
                    .rotationEffect(.degrees(180))
                    .position(x: width / 2, y: cardHeight / 2 + 8)

                // 左侧（上家）
                playerCard(game: game, index: 3, cardWidth: cardWidth, cardHeight: cardHeight)
                    .rotationEffect(.degrees(90))
                    .position(x: cardHeight / 2 + 8, y: height / 2)

                // 右侧（下家）
                playerCard(game: game, index: 1, cardWidth: cardWidth, cardHeight: cardHeight)
                    .rotationEffect(.degrees(-90))
                    .position(x: width - cardHeight / 2 - 8, y: height / 2)

                // 下方（自家）
                playerCard(game: game, index: 0, cardWidth: cardWidth, cardHeight: cardHeight)
                    .position(x: width / 2, y: height - cardHeight / 2 - 8)
            }
        }
        .frame(height: 450)
    }

    private func playerCard(game: Game, index: Int, cardWidth: CGFloat, cardHeight: CGFloat) -> some View {
        let player = game.players[index]
        let isDealer = index == game.currentDealer
        let isSelected = selectedPlayer?.id == player.id && showingActionButtons
        let currentWind = game.currentWind(for: index)

        return ZStack {
            // 主卡片
            Button(action: {
                if showingActionButtons && selectedPlayer?.id == player.id {
                    // 再次点击同一个玩家，关闭按钮
                    withAnimation {
                        showingActionButtons = false
                        selectedPlayer = nil
                    }
                } else {
                    // 选择玩家，显示按钮
                    withAnimation {
                        selectedPlayer = player
                        showingActionButtons = true
                    }
                }
            }) {
                ZStack(alignment: .topTrailing) {
                    VStack(spacing: 4) {
                        HStack(spacing: 4) {
                            Text(currentWind.displayName)
                                .font(.system(size: 14, weight: .bold))
                            Text(player.name)
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                            if isDealer {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 10))
                                    .foregroundColor(.yellow)
                            }
                        }
                        Text("\(player.score)")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(scoreColor(player.score))
                    }
                    .frame(width: cardWidth, height: cardHeight)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(uiColor: .systemBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                            )
                            .shadow(color: isDealer ? Color.yellow.opacity(0.4) : Color.black.opacity(0.1), radius: isDealer ? 6 : 4)
                    )

                    // 立直标识
                    if player.hasRiichi {
                        Image(systemName: "rectangle.fill")
                            .font(.system(size: 8))
                            .foregroundColor(.white)
                            .padding(6)
                            .background(
                                Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [.red, .red.opacity(0.7)],
                                            center: .center,
                                            startRadius: 0,
                                            endRadius: 15
                                        )
                                    )
                                    .shadow(color: .red.opacity(0.6), radius: 4)
                            )
                            .offset(x: -8, y: 8)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())

            // 操作按钮（显示在分数区上方）
            if isSelected {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        actionButton(title: "立直", color: .red, width: (cardWidth - 16) / 3) {
                            viewModel.declareRiichi(playerId: player.id)
                            withAnimation {
                                showingActionButtons = false
                                selectedPlayer = nil
                            }
                        }
                        .disabled(player.score < 1000 || player.hasRiichi)

                        actionButton(title: "荣和", color: .blue, width: (cardWidth - 16) / 3) {
                            showingRonSettlement = true
                            showingActionButtons = false
                        }

                        actionButton(title: "自摸", color: .green, width: (cardWidth - 16) / 3) {
                            showingTsumoSettlement = true
                            showingActionButtons = false
                        }
                    }
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color(uiColor: .systemBackground))
                            .shadow(color: .blue.opacity(0.3), radius: 8)
                    )
                    .offset(y: -cardHeight / 2 - 30)
                }
                .frame(width: cardWidth, height: cardHeight)
            }
        }
    }

    private func actionButton(title: String, color: Color, width: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: width, height: 32)
                .background(color)
                .cornerRadius(6)
        }
    }

    private func scoreColor(_ score: Int) -> Color {
        if score > 30000 { return .green }
        if score < 10000 { return .red }
        if score < 20000 { return .orange }
        return .primary
    }

    // MARK: - Empty State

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
    @State private var kiriage: Bool = false
    @State private var tobi: Bool = true
    @State private var playerNames = ["玩家1", "玩家2", "玩家3", "玩家4"]
    @State private var seatOrder = [0, 1, 2, 3]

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

                Section {
                    Toggle("切上满贯", isOn: $kiriage)
                    Toggle("击飞", isOn: $tobi)
                } header: {
                    Text("规则设定")
                } footer: {
                    Text("切上满贯：4番30符计为满贯。\n击飞：一家点数为负时立即结束对局。")
                }

                Section("玩家名称") {
                    ForEach(0..<4) { index in
                        HStack {
                            Text("座位\(index + 1)")
                                .foregroundColor(.secondary)
                                .frame(width: 50)
                            TextField("名称", text: $playerNames[index])
                        }
                    }
                }

                Section {
                    VStack(spacing: 12) {
                        Text("起家排定")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: 16) {
                            ForEach(0..<4) { i in
                                VStack(spacing: 4) {
                                    Text(Wind.allCases[i].displayName)
                                        .font(.system(size: 18, weight: .bold))
                                    Text(playerNames[seatOrder[i]])
                                        .font(.caption)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(i == 0 ? Color.yellow.opacity(0.2) : Color(uiColor: .systemGray6))
                                )
                            }
                        }

                        HStack(spacing: 12) {
                            Button(action: randomizeSeat) {
                                HStack {
                                    Image(systemName: "dice.fill")
                                    Text("随机排定")
                                }
                                .font(.subheadline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.purple.opacity(0.2))
                                .foregroundColor(.purple)
                                .cornerRadius(8)
                            }

                            Button(action: rotateSeat) {
                                HStack {
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                    Text("轮转")
                                }
                                .font(.subheadline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Color.blue.opacity(0.2))
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                            }
                        }
                    }
                } header: {
                    Text("起家")
                } footer: {
                    Text("东家（起家）为东一局庄家。可随机排定或手动轮转调整。")
                }
            }
            .navigationTitle("新对局")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("开始") {
                        let orderedNames = seatOrder.map { playerNames[$0] }
                        viewModel.startNewGame(gameType: gameType, kiriage: kiriage, tobi: tobi, playerNames: orderedNames)
                        dismiss()
                    }
                }
            }
        }
    }

    private func randomizeSeat() {
        withAnimation(.spring(response: 0.4)) {
            seatOrder = [0, 1, 2, 3].shuffled()
        }
    }

    private func rotateSeat() {
        withAnimation(.spring(response: 0.3)) {
            let last = seatOrder.removeLast()
            seatOrder.insert(last, at: 0)
        }
    }
}

// MARK: - Player Adjustment Sheet

struct PlayerAdjustmentSheet: View {
    let player: Player
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var adjustmentAmount = ""
    let presets = [1000, 3000, 5000, 8000, 12000]

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack {
                    Text(player.name)
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text("\(player.score)")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundColor(.blue)
                }
                .padding()

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(presets, id: \.self) { amount in
                        Button(action: { applyAdjustment(amount: amount) }) {
                            Text("+\(amount)")
                                .font(.system(.body, design: .rounded))
                                .fontWeight(.medium)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.green.opacity(0.15))
                                .foregroundColor(.green)
                                .cornerRadius(8)
                        }
                    }

                    ForEach(presets, id: \.self) { amount in
                        Button(action: { applyAdjustment(amount: -amount) }) {
                            Text("-\(amount)")
                                .font(.system(.body, design: .rounded))
                                .fontWeight(.medium)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.red.opacity(0.15))
                                .foregroundColor(.red)
                                .cornerRadius(8)
                        }
                    }
                }
                .padding(.horizontal)

                HStack {
                    TextField("自定义点数", text: $adjustmentAmount)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)

                    Button("+") {
                        if let amount = Int(adjustmentAmount) {
                            applyAdjustment(amount: amount)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .disabled(adjustmentAmount.isEmpty)

                    Button("-") {
                        if let amount = Int(adjustmentAmount) {
                            applyAdjustment(amount: -amount)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .disabled(adjustmentAmount.isEmpty)
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
            .navigationTitle("调整点数")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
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

// MARK: - Draw Sheet

struct DrawSheet: View {
    let game: Game
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTenpaiPlayers: Set<UUID> = []

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("选择听牌玩家")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .padding(.top)

                Text("听牌玩家从未听牌者处平分3000点")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                VStack(spacing: 10) {
                    ForEach(game.players) { player in
                        Button(action: {
                            if selectedTenpaiPlayers.contains(player.id) {
                                selectedTenpaiPlayers.remove(player.id)
                            } else {
                                selectedTenpaiPlayers.insert(player.id)
                            }
                        }) {
                            HStack {
                                Image(systemName: selectedTenpaiPlayers.contains(player.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selectedTenpaiPlayers.contains(player.id) ? .green : .gray)

                                Text("\(player.wind.displayName) - \(player.name)")
                                    .foregroundColor(.primary)

                                Spacer()

                                if game.players[game.currentDealer].id == player.id {
                                    Image(systemName: "star.fill")
                                        .foregroundColor(.yellow)
                                        .font(.caption)
                                }
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(selectedTenpaiPlayers.contains(player.id) ? Color.green.opacity(0.1) : Color(uiColor: .systemGray6))
                            )
                        }
                    }
                }
                .padding(.horizontal)

                if !selectedTenpaiPlayers.isEmpty && selectedTenpaiPlayers.count < 4 {
                    let tenpaiCount = selectedTenpaiPlayers.count
                    let notenCount = 4 - tenpaiCount
                    HStack(spacing: 20) {
                        VStack {
                            Text("听牌")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("+\(3000 / tenpaiCount)")
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                        }
                        Divider().frame(height: 30)
                        VStack {
                            Text("未听牌")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("-\(3000 / notenCount)")
                                .fontWeight(.bold)
                                .foregroundColor(.red)
                        }
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(uiColor: .systemGray6)))
                }

                Spacer()

                HStack(spacing: 12) {
                    Button("全员听牌") {
                        selectedTenpaiPlayers = Set(game.players.map { $0.id })
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.blue.opacity(0.2))
                    .foregroundColor(.blue)
                    .cornerRadius(8)

                    Button("全员未听牌") {
                        selectedTenpaiPlayers.removeAll()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.gray.opacity(0.2))
                    .foregroundColor(.gray)
                    .cornerRadius(8)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .navigationTitle("流局")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("确认") {
                        viewModel.recordDraw(tenpaiPlayers: Array(selectedTenpaiPlayers))
                        dismiss()
                    }
                }
            }
        }
    }
}

struct MainGameView_Previews: PreviewProvider {
    static var previews: some View {
        MainGameView()
    }
}
