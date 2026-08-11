import Foundation

class MahjongCalculator {
    /// 计算点数
    /// - Parameters:
    ///   - han: 番数 (1-13+)
    ///   - fu: 符数 (20, 25, 30, 40, 50, 60, 70, 80, 90, 100, 110)
    ///   - isDealer: 是否庄家
    ///   - isTsumo: 是否自摸
    /// - Returns: 总点数（荣和为放铳者支付，自摸为三家合计）
    static func calculatePoints(han: Int, fu: Int, isDealer: Bool, isTsumo: Bool, kiriage: Bool = false) -> Int {
        // 多倍役满
        if han >= 26 {
            return isDealer ? 192000 : 128000  // 四倍役满
        } else if han >= 20 {
            return isDealer ? 144000 : 96000   // 三倍役满
        } else if han >= 16 {
            return isDealer ? 96000 : 64000    // 两倍役满
        } else if han >= 13 {
            return isDealer ? 48000 : 32000    // 役满
        } else if han >= 11 {
            return isDealer ? 36000 : 24000    // 三倍满
        } else if han >= 8 {
            return isDealer ? 24000 : 16000    // 倍满
        } else if han >= 6 {
            return isDealer ? 18000 : 12000    // 跳满
        } else if han >= 5 {
            return isDealer ? 12000 : 8000     // 满贯
        }

        // 基础点计算（4番及以下）
        let basePoints = fu * Int(pow(2.0, Double(2 + han)))

        // 检查是否超过满贯
        // 3番60符及以上 = 满贯
        if han == 3 && fu >= 60 {
            return isDealer ? 12000 : 8000
        }
        // 4番30符：根据切上满贯规则
        if han == 4 && fu == 30 {
            if kiriage {
                return isDealer ? 12000 : 8000  // 切上满贯
            }
            // 不切上：按基础点计算
        }
        // 4番40符及以上 = 满贯
        if han == 4 && fu >= 40 {
            return isDealer ? 12000 : 8000
        }

        if isTsumo {
            if isDealer {
                let paymentPerPlayer = roundUpTo100(basePoints * 2)
                return paymentPerPlayer * 3
            } else {
                let dealerPayment = roundUpTo100(basePoints * 2)
                let nonDealerPayment = roundUpTo100(basePoints)
                return dealerPayment + nonDealerPayment * 2
            }
        } else {
            if isDealer {
                return roundUpTo100(basePoints * 6)
            } else {
                return roundUpTo100(basePoints * 4)
            }
        }
    }

    /// 向上取整到100
    private static func roundUpTo100(_ value: Int) -> Int {
        return ((value + 99) / 100) * 100
    }

    static func calculateRonScoreChanges(winner: Player, loser: Player, han: Int, fu: Int, players: [Player], dealerIndex: Int, kiriage: Bool) -> [UUID: Int] {
        let isDealer = players[dealerIndex].id == winner.id
        let points = calculatePoints(han: han, fu: fu, isDealer: isDealer, isTsumo: false, kiriage: kiriage)

        var changes: [UUID: Int] = [:]
        for player in players {
            if player.id == winner.id {
                changes[player.id] = points
            } else if player.id == loser.id {
                changes[player.id] = -points
            } else {
                changes[player.id] = 0
            }
        }
        return changes
    }

    static func calculateTsumoScoreChanges(winner: Player, han: Int, fu: Int, players: [Player], dealerIndex: Int, kiriage: Bool) -> [UUID: Int] {
        let isDealer = players[dealerIndex].id == winner.id
        let totalPoints = calculatePoints(han: han, fu: fu, isDealer: isDealer, isTsumo: true, kiriage: kiriage)

        var changes: [UUID: Int] = [:]

        if isDealer {
            let paymentPerPlayer = totalPoints / 3
            for player in players {
                if player.id == winner.id {
                    changes[player.id] = totalPoints
                } else {
                    changes[player.id] = -paymentPerPlayer
                }
            }
        } else {
            // 闲家自摸：根据番数使用固定点数或计算
            let dealerPayment: Int
            let nonDealerPayment: Int

            if han >= 26 {
                dealerPayment = 64000
                nonDealerPayment = 32000
            } else if han >= 20 {
                dealerPayment = 48000
                nonDealerPayment = 24000
            } else if han >= 16 {
                dealerPayment = 32000
                nonDealerPayment = 16000
            } else if han >= 13 {
                dealerPayment = 16000
                nonDealerPayment = 8000
            } else if han >= 11 {
                dealerPayment = 12000
                nonDealerPayment = 6000
            } else if han >= 8 {
                dealerPayment = 8000
                nonDealerPayment = 4000
            } else if han >= 6 {
                dealerPayment = 6000
                nonDealerPayment = 3000
            } else if han >= 5 {
                dealerPayment = 4000
                nonDealerPayment = 2000
            } else if han == 4 && fu == 30 && kiriage {
                dealerPayment = 4000
                nonDealerPayment = 2000
            } else if han == 4 && fu >= 40 {
                dealerPayment = 4000
                nonDealerPayment = 2000
            } else if han == 3 && fu >= 60 {
                dealerPayment = 4000
                nonDealerPayment = 2000
            } else {
                let basePoints = fu * Int(pow(2.0, Double(2 + han)))
                dealerPayment = roundUpTo100(basePoints * 2)
                nonDealerPayment = roundUpTo100(basePoints)
            }

            for player in players {
                if player.id == winner.id {
                    changes[player.id] = dealerPayment + nonDealerPayment * 2
                } else if player.id == players[dealerIndex].id {
                    changes[player.id] = -dealerPayment
                } else {
                    changes[player.id] = -nonDealerPayment
                }
            }
        }

        return changes
    }

    /// 常见番符组合
    static let commonHanFu: [(han: Int, fu: Int, description: String)] = [
        (1, 30, "1番30符"),
        (1, 40, "1番40符"),
        (1, 50, "1番50符"),
        (1, 60, "1番60符"),
        (1, 70, "1番70符"),
        (2, 20, "2番20符（仅自摸）"),
        (2, 25, "2番25符（七对子）"),
        (2, 30, "2番30符"),
        (2, 40, "2番40符"),
        (2, 50, "2番50符"),
        (2, 60, "2番60符"),
        (2, 70, "2番70符"),
        (3, 20, "3番20符（仅自摸）"),
        (3, 25, "3番25符"),
        (3, 30, "3番30符"),
        (3, 40, "3番40符"),
        (3, 50, "3番50符"),
        (3, 60, "3番60符（满贯）"),
        (3, 70, "3番70符（满贯）"),
        (4, 20, "4番20符（仅自摸）"),
        (4, 25, "4番25符"),
        (4, 30, "4番30符（满贯）"),
        (4, 40, "4番40符（满贯）"),
        (5, 0, "满贯"),
        (6, 0, "跳满"),
        (7, 0, "跳满"),
        (8, 0, "倍满"),
        (9, 0, "倍满"),
        (10, 0, "倍满"),
        (11, 0, "三倍满"),
        (12, 0, "三倍满"),
        (13, 0, "役满"),
        (16, 0, "两倍役满"),
        (20, 0, "三倍役满"),
        (26, 0, "四倍役满"),
    ]
}
