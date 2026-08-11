import SwiftUI
import Charts

struct GameResultView: View {
    let game: Game
    @ObservedObject var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    Text("对局结束")
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.top)

                    // 分数走势图
                    scoreChartView

                    // 顺位表
                    VStack(spacing: 0) {
                        ForEach(Array(rankedPlayers.enumerated()), id: \.element.id) { index, player in
                            HStack {
                                // 顺位
                                Text("\(index + 1)")
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(rankColor(index))
                                    .frame(width: 40)

                                // 玩家信息
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(player.name)
                                        .font(.headline)
                                    Text(player.wind.displayName)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                // 点数
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("\(player.score)")
                                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                                        .foregroundColor(scoreColor(player.score))

                                    // 素点差（与基准25000的差值）
                                    let diff = player.score - 25000
                                    Text(diff >= 0 ? "+\(diff)" : "\(diff)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                // Pt
                                VStack(alignment: .trailing) {
                                    let pt = calculatePt(rank: index + 1, score: player.score)
                                    Text(pt >= 0 ? "+\(pt, specifier: "%.1f")" : "\(pt, specifier: "%.1f")")
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundColor(pt >= 0 ? .green : .red)
                                    Text("Pt")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                                .frame(width: 80)
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(index == 0 ? Color.yellow.opacity(0.1) : Color(uiColor: .systemBackground))
                            )

                            if index < rankedPlayers.count - 1 {
                                Divider()
                            }
                        }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(uiColor: .secondarySystemBackground))
                    )
                    .padding(.horizontal)

                    // 各家统计数据
                    playerStatsView

                    // 说明
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Pt计算规则（M联赛）")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Text("• 顺位点：1位(+30) 2位(+10) 3位(-10) 4位(-30)")
                            .font(.caption2)
                        Text("• 素点：(实际点数 - 30000) ÷ 1000")
                            .font(.caption2)
                        Text("• Pt = 顺位点 + 素点")
                            .font(.caption2)
                    }
                    .foregroundColor(.secondary)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(uiColor: .tertiarySystemBackground))
                    )
                    .padding(.horizontal)
                }
                .padding(.bottom)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        viewModel.endGame()
                        dismiss()
                    }
                }
            }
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
                ForEach(rankedPlayers) { player in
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

    private var rankedPlayers: [Player] {
        game.players.sorted { $0.score > $1.score }
    }

    private func rankColor(_ rank: Int) -> Color {
        switch rank {
        case 0: return .yellow
        case 1: return .gray
        case 2: return .orange
        default: return .brown
        }
    }

    private func scoreColor(_ score: Int) -> Color {
        if score >= 30000 { return .green }
        if score < 20000 { return .red }
        return .primary
    }

    // M联赛Pt计算
    // 顺位点：1位+30, 2位+10, 3位-10, 4位-30
    // 素点：(实际点数 - 30000) / 1000
    // Pt = 顺位点 + 素点
    private func calculatePt(rank: Int, score: Int) -> Double {
        let rankPoints: [Int: Double] = [
            1: 30.0,
            2: 10.0,
            3: -10.0,
            4: -30.0
        ]

        let rankPt = rankPoints[rank] ?? 0.0
        let scorePt = Double(score - 30000) / 1000.0

        return rankPt + scorePt
    }
}
