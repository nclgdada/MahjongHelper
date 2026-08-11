import Foundation

enum RoundType: String, Codable {
    case ron = "荣和"
    case tsumo = "自摸"
    case draw = "流局"
    case manual = "手动调整"
}

struct Round: Identifiable, Codable {
    let id: UUID
    let roundNumber: Int
    let roundDisplayName: String  // 如"东1局 2本场"
    let timestamp: Date
    let type: RoundType
    let winnerId: UUID?  // 胡牌者ID（用于判断是否连庄）
    let loserId: UUID?  // 放铳者ID（仅荣和时有效）
    let scoreChanges: [UUID: Int] // playerId: scoreChange
    let honbaPoints: Int  // 本场附加点数
    let description: String

    init(id: UUID = UUID(),
         roundNumber: Int,
         roundDisplayName: String,
         timestamp: Date = Date(),
         type: RoundType,
         winnerId: UUID? = nil,
         loserId: UUID? = nil,
         scoreChanges: [UUID: Int],
         honbaPoints: Int = 0,
         description: String) {
        self.id = id
        self.roundNumber = roundNumber
        self.roundDisplayName = roundDisplayName
        self.timestamp = timestamp
        self.type = type
        self.winnerId = winnerId
        self.loserId = loserId
        self.scoreChanges = scoreChanges
        self.honbaPoints = honbaPoints
        self.description = description
    }
}
