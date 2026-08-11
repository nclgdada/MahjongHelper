import SwiftUI

struct PlayerScoreView: View {
    let player: Player
    let isDealer: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                // 风位和庄家标识
                HStack {
                    Text(player.wind.displayName)
                        .font(.system(size: 24, weight: .bold))
                    if isDealer {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                    }
                }

                // 玩家名
                Text(player.name)
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)

                // 点数
                Text("\(player.score)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(scoreColor)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(uiColor: .systemBackground))
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var scoreColor: Color {
        if player.score > 30000 {
            return .green
        } else if player.score < 20000 {
            return .red
        } else {
            return .primary
        }
    }
}

struct PlayerScoreView_Previews: PreviewProvider {
    static var previews: some View {
        PlayerScoreView(
            player: Player(name: "玩家1", wind: .east, score: 28500),
            isDealer: true,
            onTap: {}
        )
        .padding()
        .previewLayout(.sizeThatFits)
    }
}
