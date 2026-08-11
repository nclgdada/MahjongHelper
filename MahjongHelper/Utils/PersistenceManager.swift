import Foundation

class PersistenceManager {
    static let shared = PersistenceManager()
    private let userDefaults = UserDefaults.standard

    private let currentGameKey = "currentGame"
    private let gameHistoryKey = "gameHistory"

    private init() {}

    // MARK: - Current Game

    func saveCurrentGame(_ game: Game) {
        if let encoded = try? JSONEncoder().encode(game) {
            userDefaults.set(encoded, forKey: currentGameKey)
        }
    }

    func loadCurrentGame() -> Game? {
        guard let data = userDefaults.data(forKey: currentGameKey),
              let game = try? JSONDecoder().decode(Game.self, from: data) else {
            return nil
        }
        return game
    }

    func deleteCurrentGame() {
        userDefaults.removeObject(forKey: currentGameKey)
    }

    // MARK: - Game History

    func saveGameToHistory(_ game: Game) {
        var history = loadGameHistory()
        history.insert(game, at: 0) // 最新的在前面

        // 保留最近100局
        if history.count > 100 {
            history = Array(history.prefix(100))
        }

        if let encoded = try? JSONEncoder().encode(history) {
            userDefaults.set(encoded, forKey: gameHistoryKey)
        }
    }

    func loadGameHistory() -> [Game] {
        guard let data = userDefaults.data(forKey: gameHistoryKey),
              let history = try? JSONDecoder().decode([Game].self, from: data) else {
            return []
        }
        return history
    }

    func deleteGameFromHistory(gameId: UUID) {
        var history = loadGameHistory()
        history.removeAll { $0.id == gameId }

        if let encoded = try? JSONEncoder().encode(history) {
            userDefaults.set(encoded, forKey: gameHistoryKey)
        }
    }

    func clearAllHistory() {
        userDefaults.removeObject(forKey: gameHistoryKey)
    }
}
