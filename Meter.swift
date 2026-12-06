import Foundation

enum Language {
  static var mode = UserDefaults.standard.string(forKey: "menuLanguage") ?? "auto"
  static let prefersChinese = Locale.preferredLanguages.first?.hasPrefix("zh") ?? false
  static var chinese: Bool { mode == "zh" || (mode == "auto" && prefersChinese) }
}
func tr(_ zh: String, _ en: String) -> String { Language.chinese ? zh : en }

// Stored energy stays in Wh, including records written by version 1.0.
func displayedKWh(_ wh: Double) -> String {
  String(format: "%.5f", locale: Locale(identifier: "en_US_POSIX"), wh / 1000)
}
func meteredTime(_ seconds: Double) -> String {
  let n = Int(min(seconds.rounded(.down), 1e14))
  return String(format: "%lld:%02lld:%02lld", Int64(n / 3600), Int64((n / 60) % 60), Int64(n % 60))
}

enum MeterSource: String, Codable {
  case battery, ac
}

struct MeterTotals: Codable, Equatable {
  var batteryWh: Double = 0
  var acWh: Double = 0
  var chargingWh: Double = 0
  var batterySeconds: Double = 0
  var acSeconds: Double = 0
  var chargingSeconds: Double = 0

  fileprivate var isValid: Bool {
    [batteryWh, acWh, chargingWh, batterySeconds, acSeconds, chargingSeconds].allSatisfy {
      $0.isFinite && $0 >= 0
    }
  }

  fileprivate mutating func add(
    source: MeterSource, main: Double?, charge: Double?, seconds: Double
  ) {
    if let main {
      switch source {
      case .battery:
        batteryWh += main
        batterySeconds += seconds
      case .ac:
        acWh += main
        acSeconds += seconds
      }
    }
    if let charge, source == .ac {
      chargingWh += charge
      chargingSeconds += seconds
    }
  }
}

/// Access from a single serial context. Relaunch always starts with no previous sample.
/// Session covers the current observed source in this run. Total covers all saved runs.
struct PowerNote: Codable, Identifiable {
  var id = UUID()
  var title: String
  var started = Date()
  var ended: Date?
  var wh = 0.0
}
final class EnergyMeter {
  static let defaultFileURL: URL = {
    let base =
      FileManager().urls(for: .applicationSupportDirectory, in: .userDomainMask).first
      ?? FileManager().homeDirectoryForCurrentUser.appendingPathComponent(
        "Library/Application Support")
    return base.appendingPathComponent("MacPowerMeter", isDirectory: true)
      .appendingPathComponent("energy-v1.json")
  }()

  struct Snapshot: Codable {
    let version: Int
    let totals: MeterTotals
    var notes: [PowerNote]?
    var active: PowerNote?
  }

  private struct Reading {
    let uptime: TimeInterval
    let wallTime: TimeInterval
    let watts: Double?
    let chargingWatts: Double?
  }

  private(set) var notes: [PowerNote] = []
  private(set) var active: PowerNote?
  let fileURL: URL
  private(set) var totals = MeterTotals()
  private(set) var session = MeterTotals()
  private(set) var source: MeterSource?
  private(set) var lastSaveError: String?

  private let maxGap: TimeInterval
  private let saveInterval: TimeInterval
  private var previous: Reading?
  private var lastSaveAttempt: TimeInterval?
  private var dirty = false
  private var protectExistingFile = false

  init(
    fileURL: URL = EnergyMeter.defaultFileURL,
    maxGap: TimeInterval = 15, saveInterval: TimeInterval = 15
  ) {
    self.fileURL = fileURL
    self.maxGap = maxGap
    self.saveInterval = saveInterval
    do {
      let snapshot = try JSONDecoder().decode(Snapshot.self, from: Data(contentsOf: fileURL))
      guard snapshot.version == 1, snapshot.totals.isValid else {
        throw CocoaError(.fileReadCorruptFile)
      }
      totals = snapshot.totals
      notes = snapshot.notes ?? []
      active = snapshot.active
    } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
      // First run. The file will be created only after a measured interval.
    } catch {
      // Keep an unreadable file intact. Allow this run to meter in memory.
      protectExistingFile = true
      lastSaveError = tr(
        "原累计文件无法读取，已保留原文件。本次数据只在内存中记录。",
        "Cannot read saved totals. The original file is untouched. This run is recorded in memory only."
      )
    }
  }

  /// watts is the applicable source's measured consumption. nil marks an unavailable channel.
  /// chargingWatts is optional measured positive power into the battery while on AC.
  func record(
    source newSource: MeterSource?, watts: Double?, chargingWatts: Double? = nil,
    uptime: TimeInterval = ProcessInfo.processInfo.systemUptime,
    wallTime: TimeInterval = Date().timeIntervalSinceReferenceDate
  ) {
    if newSource != source {
      flush()
      lastSaveAttempt = nil
      previous = nil
      session = MeterTotals()
      source = newSource
    }
    guard let newSource, uptime.isFinite, wallTime.isFinite else {
      previous = nil
      return
    }
    let next = Reading(
      uptime: uptime, wallTime: wallTime, watts: Self.valid(watts),
      chargingWatts: newSource == .ac ? Self.valid(chargingWatts) : nil)
    if let old = previous {
      let dt = uptime - old.uptime
      let wallDt = wallTime - old.wallTime
      // Using both clocks also detects long sleeps when systemUptime stops advancing.
      if dt > 0, dt <= maxGap, wallDt > 0, wallDt <= maxGap, abs(dt - wallDt) <= 2 {
        let main = Self.energy(from: old.watts, to: next.watts, seconds: dt)
        let charge = Self.energy(from: old.chargingWatts, to: next.chargingWatts, seconds: dt)
        if main != nil || charge != nil {
          if let main, active != nil { active?.wh += main }
          totals.add(source: newSource, main: main, charge: charge, seconds: dt)
          session.add(source: newSource, main: main, charge: charge, seconds: dt)
          dirty = true
        }
      }
    }
    previous = next
    if lastSaveAttempt == nil {
      lastSaveAttempt = uptime
    } else if let last = lastSaveAttempt, uptime < last || uptime - last >= saveInterval {
      flush()
      lastSaveAttempt = uptime
    }
  }

  /// Call on sleep and wake. The next reading only establishes a new baseline.
  func breakContinuity() {
    previous = nil
    flush()
  }

  // UI takes a fresh sample on either side of note/reset boundaries.
  func startNote(_ title: String) {
    guard active == nil, !title.isEmpty else { return }
    active = PowerNote(title: title)
    dirty = true
    flush()
  }
  func finishNote() {
    guard var n = active else { return }
    n.ended = Date()
    notes.append(n)
    active = nil
    dirty = true
    flush()
  }
  func clearTotals() {
    totals = MeterTotals()
    session = MeterTotals()
    dirty = true
    flush()
  }
  /// Flush on normal termination. A forced kill can lose the unsaved portion of the last interval.
  func flush() {
    guard dirty, !protectExistingFile else { return }
    do {
      try FileManager().createDirectory(
        at: fileURL.deletingLastPathComponent(),
        withIntermediateDirectories: true)
      let data = try JSONEncoder().encode(
        Snapshot(version: 1, totals: totals, notes: notes, active: active))
      try data.write(to: fileURL, options: .atomic)
      dirty = false
      lastSaveError = nil
    } catch {
      lastSaveError = tr(
        "累计数据还没保存到磁盘。\(error.localizedDescription)",
        "Could not save totals. \(error.localizedDescription)")
    }
  }

  private static func valid(_ value: Double?) -> Double? {
    guard let value, value.isFinite, value >= 0 else { return nil }
    return value
  }

  private static func energy(from a: Double?, to b: Double?, seconds: Double) -> Double? {
    guard let a, let b else { return nil }
    let wh = (0.5 * a + 0.5 * b) * (seconds / 3600)
    return wh.isFinite ? wh : nil
  }
}
