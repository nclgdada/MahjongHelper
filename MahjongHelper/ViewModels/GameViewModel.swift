import Foundation
import Combine

class GameViewModel: ObservableObject {
    @Published var currentGame: Game?
    @Published var gameHistory: [Game] = []

    private let persistence = PersistenceManager.shared

    init() {
        loadCurrentGame()
        loadGameHistory()
    }

    // MARK: - Game Management

    func startNewGame(gameType: GameType, kiriage: Bool, tobi: Bool, playerNames: [String] = ["东家", "南家", "西家", "北家"]) {
        let winds: [Wind] = [.east, .south, .west, .north]
        let players = zip(playerNames, winds).map { name, wind in
            Player(name: name, wind: wind, score: 25000)
        }

        currentGame = Game(gameType: gameType, kiriage: kiriage, tobi: tobi, players: players)
        saveCurrentGame()
    }

    func endGame() {
        guard var game = currentGame else { return }
        game.isFinished = true
        game.endTime = Date()

        persistence.saveGameToHistory(game)
        persistence.deleteCurrentGame()

        currentGame = nil
        loadGameHistory()
    }

    func deleteGame(gameId: UUID) {
        persistence.deleteGameFromHistory(gameId: gameId)
        loadGameHistory()
    }

    // MARK: - Score Management

    func recordRon(winner: Player, loser: Player, han: Int, fu: Int, description: String) {
        guard var game = currentGame else { return }

        let honbaPoints = game.honbaCount * 300

        var scoreChanges = MahjongCalculator.calculateRonScoreChanges(
            winner: winner,
            loser: loser,
            han: han,
            fu: fu,
            players: game.players,
            dealerIndex: game.currentDealer,
            kiriage: game.kiriage
        )

        scoreChanges[winner.id] = (scoreChanges[winner.id] ?? 0) + honbaPoints + (game.riichiSticks * 1000)
        scoreChanges[loser.id] = (scoreChanges[loser.id] ?? 0) - honbaPoints

        for i in 0..<game.players.count {
            if let change = scoreChanges[game.players[i].id] {
                game.players[i].score += change
            }
            // 更新统计数据
            if game.players[i].id == winner.id {
                game.players[i].ronCount += 1
            } else if game.players[i].id == loser.id {
                game.players[i].dealInCount += 1
            }
        }

        let round = Round(
            roundNumber: game.currentRoundNumber,
            roundDisplayName: game.roundDisplayName + game.honbaDisplayName,
            type: .ron,
            winnerId: winner.id,
            loserId: loser.id,
            scoreChanges: scoreChanges,
            honbaPoints: honbaPoints,
            description: "\(winner.name) 荣和 \(loser.name) - \(description)"
        )

        game.rounds.append(round)
        game.riichiSticks = 0

        // 清除所有玩家的立直状态
        for i in 0..<game.players.count {
            game.players[i].hasRiichi = false
        }

        let isDealer = game.players[game.currentDealer].id == winner.id
        if isDealer {
            game.honbaCount += 1
        } else {
            game.currentDealer = (game.currentDealer + 1) % 4
            game.honbaCount = 0
            game.currentRoundNumber += 1
            if game.currentRoundNumber > 4 && game.currentRoundWind == .east {
                game.currentRoundWind = .south
            }
        }

        currentGame = game
        saveCurrentGame()

        // 检查是否需要自动结束对局
        checkGameEnd()
    }

    func recordTsumo(winner: Player, han: Int, fu: Int, description: String) {
        guard var game = currentGame else { return }

        let honbaPerPlayer = game.honbaCount * 100
        let totalHonbaPoints = honbaPerPlayer * 3

        var scoreChanges = MahjongCalculator.calculateTsumoScoreChanges(
            winner: winner,
            han: han,
            fu: fu,
            players: game.players,
            dealerIndex: game.currentDealer,
            kiriage: game.kiriage
        )

        scoreChanges[winner.id] = (scoreChanges[winner.id] ?? 0) + totalHonbaPoints + (game.riichiSticks * 1000)
        for player in game.players where player.id != winner.id {
            scoreChanges[player.id] = (scoreChanges[player.id] ?? 0) - honbaPerPlayer
        }

        for i in 0..<game.players.count {
            if let change = scoreChanges[game.players[i].id] {
                game.players[i].score += change
            }
            // 更新统计数据
            if game.players[i].id == winner.id {
                game.players[i].tsumoCount += 1
            }
        }

        let round = Round(
            roundNumber: game.currentRoundNumber,
            roundDisplayName: game.roundDisplayName + game.honbaDisplayName,
            type: .tsumo,
            winnerId: winner.id,
            scoreChanges: scoreChanges,
            honbaPoints: totalHonbaPoints,
            description: "\(winner.name) 自摸 - \(description)"
        )

        game.rounds.append(round)
        game.riichiSticks = 0

        // 清除所有玩家的立直状态
        for i in 0..<game.players.count {
            game.players[i].hasRiichi = false
        }

        let isDealer = game.players[game.currentDealer].id == winner.id
        if isDealer {
            game.honbaCount += 1
        } else {
            game.currentDealer = (game.currentDealer + 1) % 4
            game.honbaCount = 0
            game.currentRoundNumber += 1
            if game.currentRoundNumber > 4 && game.currentRoundWind == .east {
                game.currentRoundWind = .south
            }
        }

        currentGame = game
        saveCurrentGame()

        // 检查是否需要自动结束对局
        checkGameEnd()
    }

    func recordDraw(tenpaiPlayers: [UUID] = [], description: String = "流局") {
        guard var game = currentGame else { return }

        var scoreChanges: [UUID: Int] = [:]

        if !tenpaiPlayers.isEmpty && tenpaiPlayers.count < 4 {
            let tenpaiCount = tenpaiPlayers.count
            let notenCount = 4 - tenpaiCount
            let pointsPerNoten = 3000 / notenCount
            let pointsPerTenpai = 3000 / tenpaiCount

            for player in game.players {
                if tenpaiPlayers.contains(player.id) {
                    scoreChanges[player.id] = pointsPerTenpai
                } else {
                    scoreChanges[player.id] = -pointsPerNoten
                }
            }

            for i in 0..<game.players.count {
                if let change = scoreChanges[game.players[i].id] {
                    game.players[i].score += change
                }
            }
        } else {
            for player in game.players {
                scoreChanges[player.id] = 0
            }
        }

        let round = Round(
            roundNumber: game.currentRoundNumber,
            roundDisplayName: game.roundDisplayName + game.honbaDisplayName,
            type: .draw,
            scoreChanges: scoreChanges,
            honbaPoints: 0,
            description: description
        )

        game.rounds.append(round)

        // 清除所有玩家的立直状态
        for i in 0..<game.players.count {
            game.players[i].hasRiichi = false
        }

        // 流局：本场+1，庄家听牌则连庄，否则轮庄
        let dealerTenpai = tenpaiPlayers.contains(game.players[game.currentDealer].id)
        game.honbaCount += 1
        if !dealerTenpai {
            game.currentDealer = (game.currentDealer + 1) % 4
            game.currentRoundNumber += 1
            if game.currentRoundNumber > 4 && game.currentRoundWind == .east {
                game.currentRoundWind = .south
            }
        }

        currentGame = game
        saveCurrentGame()

        // 检查是否需要自动结束对局
        checkGameEnd()
    }

    func adjustScore(playerId: UUID, amount: Int, description: String) {
        guard var game = currentGame else { return }

        var scoreChanges: [UUID: Int] = [:]
        for player in game.players {
            scoreChanges[player.id] = player.id == playerId ? amount : 0
        }

        for i in 0..<game.players.count {
            if let change = scoreChanges[game.players[i].id] {
                game.players[i].score += change
            }
        }

        let round = Round(
            roundNumber: game.currentRoundNumber,
            roundDisplayName: game.roundDisplayName,
            type: .manual,
            scoreChanges: scoreChanges,
            honbaPoints: 0,
            description: description
        )

        game.rounds.append(round)
        currentGame = game
        saveCurrentGame()
    }

    func undoLastRound() {
        guard var game = currentGame, !game.rounds.isEmpty else { return }

        let lastRound = game.rounds.removeLast()

        for i in 0..<game.players.count {
            if let change = lastRound.scoreChanges[game.players[i].id] {
                game.players[i].score -= change
            }
        }

        currentGame = game
        saveCurrentGame()
    }

    // MARK: - Riichi

    func declareRiichi(playerId: UUID) {
        guard var game = currentGame else { return }
        guard let playerIndex = game.players.firstIndex(where: { $0.id == playerId }) else { return }

        game.players[playerIndex].score -= 1000
        game.players[playerIndex].hasRiichi = true
        game.players[playerIndex].riichiCount += 1
        game.riichiSticks += 1

        currentGame = game
        saveCurrentGame()
    }

    // MARK: - Persistence

    private func saveCurrentGame() {
        guard let game = currentGame else { return }
        persistence.saveCurrentGame(game)
    }

    private func loadCurrentGame() {
        currentGame = persistence.loadCurrentGame()
    }

    private func loadGameHistory() {
        gameHistory = persistence.loadGameHistory()
    }

    // MARK: - Game End Check

    private func checkGameEnd() {
        guard var game = currentGame else { return }

        // 检查击飞规则
        if game.tobi {
            let hasNegativeScore = game.players.contains { $0.score < 0 }
            if hasNegativeScore {
                game.isFinished = true
                game.endTime = Date()
                currentGame = game
                saveCurrentGame()
                return
            }
        }

        // 检查是否到达最终局
        let maxRounds = game.gameType.totalRounds
        let isFinalWind = (game.gameType == .tonpuu && game.currentRoundWind == .east) ||
                          (game.gameType == .hanchan && game.currentRoundWind == .south)
        let isFinalRound = game.currentRoundNumber > maxRounds

        if isFinalWind && isFinalRound {
            game.isFinished = true
            game.endTime = Date()
            currentGame = game
            saveCurrentGame()
        }
    }

    // MARK: - Helper

    func getPlayer(by id: UUID) -> Player? {
        return currentGame?.players.first { $0.id == id }
    }
}
