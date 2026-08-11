import Foundation

struct HandResult {
    let han: Int        // 番数
    let fu: Int         // 符数
    let isDealer: Bool  // 是否庄家
    let isTsumo: Bool   // 是否自摸

    var totalPoints: Int {
        MahjongCalculator.calculatePoints(han: han, fu: fu, isDealer: isDealer, isTsumo: isTsumo)
    }
}
