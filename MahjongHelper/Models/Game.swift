import Foundation

enum GameType: String, Codable {
    case tonpuu = "东风战"
    case hanchan = "半庄战"

    var totalRounds: Int {
        switch self {
        case .tonpuu: return 4  // 东一到东四
        case .hanchan: return 8  // 东一到东四，南一到南四
        }
    }
}

enum RoundWind: String, Codable {
    case east = "东"
    case south = "南"

    var displayName: String { rawValue }
}

struct Game: Identifiable, Codable {
    let id: UUID
    let startTime: Date
    var endTime: Date?
    let gameType: GameType
    let kiriage: Bool  // 切上满贯规则：4番30符是否算作满贯
    let tobi: Bool  // 击飞规则：一家点数为负时立即结束对局
    var players: [Player]
    var rounds: [Round]
    var currentRoundNumber: Int
    var currentRoundWind: RoundWind  // 当前场风（东场/南场）
    var currentDealer: Int  // 当前庄家索引 (0-3)
    var honbaCount: Int  // 本场数（连庄次数）
    var riichiSticks: Int  // 立直棒数量
    var isFinished: Bool

    init(id: UUID = UUID(),
         startTime: Date = Date(),
         gameType: GameType = .hanchan,
         kiriage: Bool = false,
         tobi: Bool = true,
         players: [Player],
         rounds: [Round] = [],
         currentRoundNumber: Int = 1,
         currentRoundWind: RoundWind = .east,
         currentDealer: Int = 0,
         honbaCount: Int = 0,
         riichiSticks: Int = 0,
         isFinished: Bool = false) {
        self.id = id
        self.startTime = startTime
        self.gameType = gameType
        self.kiriage = kiriage
        self.tobi = tobi
        self.players = players
        self.rounds = rounds
        self.currentRoundNumber = currentRoundNumber
        self.currentRoundWind = currentRoundWind
        self.currentDealer = currentDealer
        self.honbaCount = honbaCount
        self.riichiSticks = riichiSticks
        self.isFinished = isFinished
    }

    var duration: String {
        let end = endTime ?? Date()
        let interval = end.timeIntervalSince(startTime)
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        return hours > 0 ? "\(hours)小时\(minutes)分钟" : "\(minutes)分钟"
    }

    var roundDisplayName: String {
        let roundInWind = ((currentRoundNumber - 1) % 4) + 1
        return "\(currentRoundWind.displayName)\(roundInWind)局"
    }

    var honbaDisplayName: String {
        return honbaCount > 0 ? " \(honbaCount)本场" : ""
    }

    var dealerPlayer: Player {
        return players[currentDealer]
    }

    // 获取玩家在当前局的实际风位（考虑庄家轮换）
    func currentWind(for playerIndex: Int) -> Wind {
        // 计算玩家相对于当前庄家的位置
        let offset = (playerIndex - currentDealer + 4) % 4
        return Wind.allCases[offset]
    }
}
