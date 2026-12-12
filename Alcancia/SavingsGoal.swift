import Foundation

struct SavingsGoal: Identifiable, Equatable {
  let id: UUID
  let bankName: String
  let name: String
  let available: Int
  let target: Int
  var targetDate: Date?
  var completed = false
  var catalogBankID: String?
  var catalogShared: Bool?
  var currency: String?
  var bankID: String { catalogBankID ?? bankName }

  static let skates = SavingsGoal(
    id: UUID(), bankName: "Xavier", name: "Patines", available: 42_000, target: 120_000,
    targetDate: Calendar.current.date(from: DateComponents(year: 2027, month: 2, day: 8)))
  static let trip = SavingsGoal(
    id: UUID(), bankName: "Josefina", name: "Un viaje", available: 65_000, target: 200_000)
  static let familyTrip = SavingsGoal(
    id: UUID(), bankName: "Vacaciones", name: "Viaje familiar", available: 90_000, target: 300_000)
  static let book = SavingsGoal(
    id: UUID(), bankName: "Xavier", name: "Libro de aventuras", available: 42_000, target: 30_000,
    completed: true)

  var shared: Bool { catalogShared ?? (bankName == "Vacaciones") }
  var remaining: Int { max(0, target - available) }
  var canComplete: Bool { !completed && available >= target }
  var progress: Double { completed ? 1 : min(Double(max(0, available)) / Double(target), 1) }

  struct WeeklyPlan: Equatable {
    let weeks: Int
    let amount: Int
  }

  func weeklyPlan(from now: Date = .now, calendar: Calendar = .current) -> WeeklyPlan? {
    guard let targetDate else { return nil }
    let start = calendar.startOfDay(for: now)
    let end = calendar.startOfDay(for: targetDate)
    guard end >= start else { return nil }
    let days = calendar.dateComponents([.day], from: start, to: end).day ?? 0
    let weeks = max(1, (days + 6) / 7)
    return WeeklyPlan(weeks: weeks, amount: (remaining + weeks - 1) / weeks)
  }
}

struct SavingsGoalDraft: Equatable {
  let name: String
  let target: Int
  let targetDate: Date?

  static let maximumTarget = 10_000_000_000
  static let maximumNameLength = 120

  static func suggestedDate(
    target: Int, balance: Int, weekly: Int, now: Date = .now, calendar: Calendar = .current
  ) -> Date? {
    guard (1...maximumTarget).contains(target), weekly > 0 else { return nil }
    let remaining = max(0, target - max(0, balance))
    let weeks = remaining == 0 ? 0 : (remaining - 1) / weekly + 1
    return calendar.date(byAdding: .weekOfYear, value: weeks, to: calendar.startOfDay(for: now))
  }
}
