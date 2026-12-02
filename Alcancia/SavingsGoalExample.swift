import Foundation

struct SavingsGoalExample {
  let name: String
  let available: Int
  let target: Int
  let shared: Bool

  static let skates = SavingsGoalExample(
    name: "Patines", available: 420, target: 1200, shared: false)
  static let trip = SavingsGoalExample(
    name: "Un viaje", available: 650, target: 2000, shared: false)
  static let familyTrip = SavingsGoalExample(
    name: "Viaje familiar", available: 900, target: 3000, shared: true)

  var remaining: Int { max(0, target - available) }
  var progress: Double { min(Double(available) / Double(target), 1) }
  var weekly: Int { (remaining + 5) / 6 }
}
