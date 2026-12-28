import SwiftUI
import UIKit
import XCTest
@testable import Alcancia

/// Comprueba las piezas del diseño infantil que calculan datos o los conservan.
@MainActor
final class DreamDesignTests: XCTestCase {
  func testGoalsSavedBeforeDrawingsStillDecode() throws {
    let id = UUID().uuidString
    let old = """
      {"id":"\(id)","name":"Patines","target":500,"reached":false,\
      "completed":false,"completedByMember":false}
      """
    let goal = try JSONDecoder().decode(FamilyBank.Goal.self, from: Data(old.utf8))
    XCTAssertNil(goal.symbol)
    XCTAssertEqual(DreamArtwork.goalSymbol(name: goal.name, chosen: goal.symbol), "🛼")
  }

  func testOnlyListedDrawingsAreAccepted() {
    XCTAssertEqual(DreamArtwork.validatedGoalSymbol("🔭"), "🔭")
    XCTAssertNil(DreamArtwork.validatedGoalSymbol("texto ajeno"))
    XCTAssertNil(DreamArtwork.validatedGoalSymbol(nil))
    XCTAssertEqual(DreamArtwork.goalSymbol(name: "Algo especial", chosen: nil), "⭐️")
    XCTAssertEqual(DreamArtwork.goalOptions(for: "Patines", chosen: nil).first, "🛼")
    XCTAssertEqual(
      DreamArtwork.goalOptions(for: "Patines", chosen: nil).count, DreamArtwork.goalOptions.count)
  }

  func testWeeklyPlanReachesTheTargetWithoutExceedingIt() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Santo_Domingo"))
    let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 27)))
    var goal = SavingsGoal(
      id: UUID(), bankName: "Xavier", name: "Patines", available: 300, target: 501)
    goal.targetDate = calendar.date(byAdding: .day, value: 28, to: now)

    let steps = goal.weeklySteps(from: now, calendar: calendar)
    XCTAssertEqual(steps.map(\.amount).reduce(goal.available, +), goal.target)
    XCTAssertEqual(steps.last?.total, goal.target)
    XCTAssertTrue(steps.allSatisfy { $0.amount > 0 && $0.total <= goal.target })
    XCTAssertEqual(goal.weeklySteps(limit: 2, from: now, calendar: calendar).count, 2)

    goal.targetDate = nil
    XCTAssertTrue(goal.weeklySteps(from: now, calendar: calendar).isEmpty)
  }

  func testTrailFollowsProgressAndKeepsTheDrawingVisible() {
    let points = TrailPath.points(in: CGSize(width: 330, height: 200))
    XCTAssertEqual(TrailPath.position(at: 0, points: points), points[0])
    XCTAssertEqual(TrailPath.position(at: 1, points: points).x, points[4].x, accuracy: 0.01)
    XCTAssertEqual(TrailPath.position(at: 7, points: points).x, points[4].x, accuracy: 0.01)
    XCTAssertEqual(TrailPath.position(at: -1, points: points), points[0])
    let arrived = TrailPath.characterPosition(at: 1, points: points, clearance: 60)
    XCTAssertLessThanOrEqual(arrived.x, points[4].x - 60)
    XCTAssertEqual(
      TrailPath.characterPosition(at: 0.5, points: points, clearance: 60),
      TrailPath.position(at: 0.5, points: points))
  }

  func testDepositConceptAcceptsOneLineOfText() {
    XCTAssertTrue(DepositConcepts.isValid("Mesada semanal"))
    XCTAssertTrue(DepositConcepts.isValid("Venta de limonada"))
    XCTAssertFalse(DepositConcepts.isValid("   "))
    XCTAssertFalse(DepositConcepts.isValid("Una línea\notra línea"))
    XCTAssertFalse(DepositConcepts.isValid(String(repeating: "a", count: 121)))
  }

  func testAvatarCutoutRemovesOnlyWhiteBackgrounds() throws {
    let avatar = try XCTUnwrap(UIImage(named: "AnimalMiembroChico1"))
    let cutout = try XCTUnwrap(AvatarCutout.removeWhiteBackground(from: avatar)?.cgImage)
    XCTAssertLessThanOrEqual(max(cutout.width, cutout.height), 384)
    XCTAssertEqual(alpha(of: cutout, x: 2, y: 2), 0)
    XCTAssertEqual(alpha(of: cutout, x: cutout.width / 2, y: cutout.height / 2), 255)

    let photo = UIGraphicsImageRenderer(size: CGSize(width: 80, height: 80)).image { context in
      UIColor.brown.setFill()
      context.fill(CGRect(x: 0, y: 0, width: 80, height: 80))
    }
    XCTAssertNil(AvatarCutout.removeWhiteBackground(from: photo))
  }

  private func alpha(of image: CGImage, x: Int, y: Int) -> Int {
    var pixel = [UInt8](repeating: 0, count: 4)
    let context = CGContext(
      data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    context?.draw(
      image, in: CGRect(x: -x, y: y - image.height + 1, width: image.width, height: image.height))
    return Int(pixel[3])
  }
}
