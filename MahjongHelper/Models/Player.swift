import Foundation

enum Wind: String, Codable, CaseIterable {
    case east = "東"
    case south = "南"
    case west = "西"
    case north = "北"

    var displayName: String { rawValue }
}

struct Player: Identifiable, Codable {
    let id: UUID
    var name: String
    var wind: Wind
    var score: Int
    var hasRiichi: Bool  // 是否已立直

    // 统计数据
    var riichiCount: Int  // 立直次数
    var tsumoCount: Int  // 自摸次数
    var ronCount: Int  // 荣和次数
    var dealInCount: Int  // 放铳次数

    init(id: UUID = UUID(), name: String, wind: Wind, score: Int = 25000, hasRiichi: Bool = false,
         riichiCount: Int = 0, tsumoCount: Int = 0, ronCount: Int = 0, dealInCount: Int = 0) {
        self.id = id
        self.name = name
        self.wind = wind
        self.score = score
        self.hasRiichi = hasRiichi
        self.riichiCount = riichiCount
        self.tsumoCount = tsumoCount
        self.ronCount = ronCount
        self.dealInCount = dealInCount
    }
}
