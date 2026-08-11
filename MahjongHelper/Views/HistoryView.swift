import SwiftUI
import Charts

struct HistoryView: View {
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedGame: Game?

    var body: some View {
        NavigationView {
            Group {
                if viewModel.gameHistory.isEmpty {
                    emptyStateView
                } else {
                    List {
                        ForEach(viewModel.gameHistory) { game in
                            Button(action: {
                                selectedGame = game
                            }) {
                                GameHistoryRow(game: game)
                            }
                            .foregroundColor(.primary)
                        }
                        .onDelete(perform: deleteGames)
                    }
                }
            }
            .navigationTitle("历史记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $selectedGame) { game in
                GameDetailView(game: game)
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("暂无历史记录")
                .font(.headline)
                .foregroundColor(.secondary)
        }
    }

    private func deleteGames(at offsets: IndexSet) {
        for index in offsets {
            let game = viewModel.gameHistory[index]
            viewModel.deleteGame(gameId: game.id)
        }
    }
}

struct GameHistoryRow: View {
    let game: Game

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(game.gameType.rawValue)
                    .font(.headline)

                Spacer()

                Text(game.startTime.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("共 \(game.rounds.count) 局")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("·")
                    .foregroundColor(.secondary)

                Text("时长 \(game.duration)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // 最终排名
            HStack(spacing: 12) {
                ForEach(game.players.sorted(by: { $0.score > $1.score }).prefix(3)) { player in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.name)
                            .font(.caption2)
                        Text("\(player.score)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(scoreColor(for: player.score))
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func scoreColor(for score: Int) -> Color {
        if score > 30000 {
            return .green
        } else if score < 20000 {
            return .red
        } else {
            return .primary
        }
    }
}

struct GameDetailView: View {
    let game: Game
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // 对局信息
                    VStack(alignment: .leading, spacing: 12) {
                        Text("对局信息")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 8) {
                            infoRow(label: "对局类型", value: game.gameType.rawValue)
                            infoRow(label: "开始时间", value: game.startTime.formatted(date: .long, time: .shortened))
                            if let endTime = game.endTime {
                                infoRow(label: "结束时间", value: endTime.formatted(date: .long, time: .shortened))
                            }
                            infoRow(label: "总局数", value: "\(game.rounds.count)")
                            infoRow(label: "对局时长", value: game.duration)
                        }
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(uiColor: .secondarySystemBackground))
                        )
                        .padding(.horizontal)
                    }

                    // 分数走势图
                    scoreChartView

                    // 最终分数
                    VStack(alignment: .leading, spacing: 12) {
                        Text("最终分数")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 8) {
                            ForEach(game.players.sorted(by: { $0.score > $1.score })) { player in
                                HStack {
                                    Text("\(player.wind.displayName) - \(player.name)")
                                    Spacer()
                                    Text("\(player.score)")
                                        .fontWeight(.semibold)
                                        .foregroundColor(scoreColor(for: player.score))
                                }
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(uiColor: .tertiarySystemBackground))
                                )
                            }
                        }
                        .padding(.horizontal)
                    }

                    // 各家统计数据
                    playerStatsView

                    // 对局记录
                    VStack(alignment: .leading, spacing: 12) {
                        Text("对局记录")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 8) {
                            ForEach(game.rounds.reversed()) { round in
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(round.roundDisplayName)
                                            .font(.headline)

                                        Spacer()

                                        Text(round.type.rawValue)
                                            .font(.caption)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(typeColor(round.type).opacity(0.2))
                                            .foregroundColor(typeColor(round.type))
                                            .cornerRadius(4)
                                    }

                                    Text(round.description)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)

                                    // 分数变化
                                    HStack(spacing: 8) {
                                        ForEach(game.players) { player in
                                            if let change = round.scoreChanges[player.id], change != 0 {
                                                Text("\(player.wind.displayName) \(change > 0 ? "+" : "")\(change)")
                                                    .font(.caption)
                                                    .foregroundColor(change > 0 ? .green : .red)
                                            }
                                        }
                                    }

                                    Text(round.timestamp.formatted(date: .omitted, time: .shortened))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(uiColor: .secondarySystemBackground))
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("对局详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
        }
    }

    // 分数走势图
    private var scoreChartView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("分数走势")
                .font(.headline)
                .padding(.horizontal)

            if #available(iOS 16.0, *) {
                Chart {
                    ForEach(game.players) { player in
                        ForEach(Array(scoreHistory(for: player).enumerated()), id: \.offset) { index, point in
                            LineMark(
                                x: .value("局数", index),
                                y: .value("分数", point.score)
                            )
                            .foregroundStyle(by: .value("玩家", player.name))
                            .symbol(by: .value("玩家", player.name))
                        }
                    }
                }
                .frame(height: 200)
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(position: .bottom)
                }
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(uiColor: .secondarySystemBackground))
                )
                .padding(.horizontal)
            } else {
                Text("分数走势图需要 iOS 16.0+")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding()
            }
        }
    }

    // 各家统计数据
    private var playerStatsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("对局数据")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 8) {
                ForEach(game.players.sorted(by: { $0.score > $1.score })) { player in
                    VStack(spacing: 8) {
                        HStack {
                            Text("\(player.wind.displayName) - \(player.name)")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                        }

                        HStack(spacing: 16) {
                            statItem(label: "立直", value: player.riichiCount, color: .orange)
                            statItem(label: "自摸", value: player.tsumoCount, color: .green)
                            statItem(label: "荣和", value: player.ronCount, color: .blue)
                            statItem(label: "放铳", value: player.dealInCount, color: .red)
                        }
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(uiColor: .secondarySystemBackground))
                    )
                }
            }
            .padding(.horizontal)
        }
    }

    private func statItem(label: String, value: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text("\(value)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
    }

    // 计算每个玩家的分数历史
    private func scoreHistory(for player: Player) -> [(round: Int, score: Int)] {
        var history: [(round: Int, score: Int)] = [(0, 25000)]
        var currentScore = 25000

        for (index, round) in game.rounds.enumerated() {
            if let change = round.scoreChanges[player.id] {
                currentScore += change
            }
            history.append((index + 1, currentScore))
        }

        return history
    }

    private func scoreColor(for score: Int) -> Color {
        if score > 30000 {
            return .green
        } else if score < 20000 {
            return .red
        } else {
            return .primary
        }
    }

    private func typeColor(_ type: RoundType) -> Color {
        switch type {
        case .ron: return .blue
        case .tsumo: return .green
        case .draw: return .gray
        case .manual: return .orange
        }
    }
}

struct HistoryView_Previews: PreviewProvider {
    static var previews: some View {
        HistoryView(viewModel: GameViewModel())
    }
}
