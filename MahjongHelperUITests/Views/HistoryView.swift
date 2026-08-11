import SwiftUI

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
            List {
                // 对局信息
                Section("对局信息") {
                    HStack {
                        Text("对局类型")
                        Spacer()
                        Text(game.gameType.rawValue)
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("开始时间")
                        Spacer()
                        Text(game.startTime.formatted(date: .long, time: .shortened))
                            .foregroundColor(.secondary)
                    }

                    if let endTime = game.endTime {
                        HStack {
                            Text("结束时间")
                            Spacer()
                            Text(endTime.formatted(date: .long, time: .shortened))
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack {
                        Text("总局数")
                        Spacer()
                        Text("\(game.rounds.count)")
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("对局时长")
                        Spacer()
                        Text(game.duration)
                            .foregroundColor(.secondary)
                    }
                }

                // 最终分数
                Section("最终分数") {
                    ForEach(game.players.sorted(by: { $0.score > $1.score })) { player in
                        HStack {
                            Text("\(player.wind.displayName) - \(player.name)")
                            Spacer()
                            Text("\(player.score)")
                                .fontWeight(.semibold)
                                .foregroundColor(scoreColor(for: player.score))
                        }
                    }
                }

                // 对局记录
                Section("对局记录") {
                    ForEach(game.rounds.reversed()) { round in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("第 \(round.roundNumber) 局")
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
                        .padding(.vertical, 4)
                    }
                }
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
