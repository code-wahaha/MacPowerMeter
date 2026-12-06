import AppKit
import SwiftUI

final class Display: ObservableObject {
  @Published var revision = 0
  let meter: EnergyMeter
  var fans = ""
  var sampledAt = Date()
  var watts: Double?
  var source: MeterSource?
  var sync: () -> Void = {}
  var resize: () -> Void = {}
  init(_ meter: EnergyMeter) { self.meter = meter }
  func start(_ text: String) {
    let name = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
    guard !name.isEmpty else { return }
    sync()
    meter.startNote(name)
    revision += 1
    resize()
  }
  func finish() {
    sync()
    meter.finishNote()
    revision += 1
    resize()
  }
  func clear() {
    sync()
    meter.clearTotals()
    revision += 1
    resize()
  }
}

struct Panel: View {
  @ObservedObject var d: Display
  @State private var adding = false
  @State private var confirming = false
  @State private var title = ""
  @FocusState private var inputFocus: Bool
  var sourceName: String {
    switch d.source {
    case .ac: return tr("已插电", "On AC")
    case .battery: return tr("电池供电", "On battery")
    case nil: return tr("电源状态未知", "Supply unknown")
    }
  }
  func metric(_ name: String, _ symbol: String, _ value: Double, _ seconds: Double) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Label(name, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text(displayedKWh(value)).font(.system(size: 22, weight: .medium)).monospacedDigit()
          .lineLimit(1).minimumScaleFactor(0.65)
        Text("kWh").fixedSize().font(.caption).foregroundStyle(.secondary)
      }
      Text(tr("已计量 ", "Time ") + meteredTime(seconds)).font(.caption2).foregroundStyle(.secondary)
        .monospacedDigit()
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  func note(_ n: PowerNote, _ index: Int, _ running: Bool) -> some View {
    HStack(spacing: 7) {
      Text(String(format: "%02d", index)).font(.caption).foregroundStyle(.secondary)
        .monospacedDigit()
      Text(n.title).lineLimit(1).help(n.title)
      Spacer(minLength: 2)
      Text(displayedKWh(n.wh) + " kWh").fixedSize().monospacedDigit().font(.callout)
      if running { Button(tr("结束", "End")) { d.finish() }.controlSize(.small) }
    }.padding(.vertical, 3).accessibilityElement(children: .contain)
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text(tr("电耗表", "Power Meter")).font(.system(size: 16, weight: .semibold))
        Spacer()
        Circle().fill(d.source == nil ? Color.secondary : Color(red: 0.38, green: 0.55, blue: 0.39))
          .frame(width: 7, height: 7)
        Text(sourceName).foregroundStyle(.secondary).font(.caption)
      }
      VStack(alignment: .leading, spacing: 0) {
        Text(tr("当前整机功率", "Current system power")).foregroundStyle(.secondary).font(.caption)
        HStack(alignment: .firstTextBaseline, spacing: 5) {
          Text(d.watts.map { String(format: "%.1f", $0) } ?? "—").font(
            .system(size: 46, weight: .medium)
          ).monospacedDigit()
          Text("W").font(.title3).foregroundStyle(.secondary)
        }
        HStack(spacing: 4) {
          Text(tr("最近采样", "Sampled"))
          Text(d.sampledAt, format: .dateTime.hour().minute().second())
          Text(tr("· 约每秒刷新", "· about once a second"))
        }.font(.caption).foregroundStyle(.secondary).monospacedDigit()
        if !d.fans.isEmpty {
          Text(d.fans).font(.caption).foregroundStyle(.secondary).monospacedDigit()
        }
        if d.watts == nil || d.source == nil {
          Text(tr("暂时读不到数据，这段时间暂停累计。", "No reading available. Metering is paused.")).font(.caption)
            .foregroundStyle(.secondary)
        }
      }
      HStack {
        Text(tr("累计用电", "Energy used")).font(.headline)
        Spacer()
        Text(tr("从上次清空起", "Since last reset")).font(.caption).foregroundStyle(.secondary)
      }
      HStack(alignment: .firstTextBaseline) {
        Text(tr("合计", "Total"))
        Spacer()
        Text(displayedKWh(d.meter.totals.acWh + d.meter.totals.batteryWh) + " kWh").font(
          .title3.weight(.semibold)
        ).monospacedDigit()
      }
      HStack(spacing: 12) {
        metric(tr("插电时", "On AC"), "powerplug", d.meter.totals.acWh, d.meter.totals.acSeconds)
        Divider()
        metric(
          tr("用电池时", "On battery"), "battery.75", d.meter.totals.batteryWh,
          d.meter.totals.batterySeconds)
      }
      .padding(12).background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
      .fixedSize(horizontal: false, vertical: true)
      HStack {
        Text(tr("用电小记", "Energy notes")).font(.headline)
        Spacer()
        if d.meter.active == nil {
          Button(adding ? tr("取消", "Cancel") : tr("＋ 新小记", "＋ New note")) {
            adding.toggle()
            if adding { inputFocus = true }
            d.resize()
          }.controlSize(.small)
        } else {
          Text(tr("计量中", "Recording")).font(.caption).foregroundStyle(.secondary)
        }
      }
      if adding && d.meter.active == nil {
        HStack {
          TextField(tr("小记名称，如「导出视频」", "Name, e.g. Video export"), text: $title).focused(
            $inputFocus
          ).onSubmit { begin() }
          Button(tr("开始计量", "Start")) { begin() }.disabled(
            title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
          ).controlSize(.small)
        }
      }
      if let n = d.meter.active { note(n, d.meter.notes.count + 1, true) }
      if d.meter.notes.isEmpty && d.meter.active == nil && !adding {
        Text(tr("还没有小记。开始一件事时，点「新小记」。", "Choose New note to measure a task.")).font(.caption)
          .foregroundStyle(.secondary).padding(.vertical, 4)
      }
      if !d.meter.notes.isEmpty {
        ScrollView(.vertical) {
          LazyVStack(spacing: 1) {
            ForEach(d.meter.notes.indices.reversed(), id: \.self) { i in
              note(d.meter.notes[i], i + 1, false)
            }
          }
        }.frame(height: min(CGFloat(d.meter.notes.count) * 27, 108))
      }
      Divider()
      HStack {
        Label(tr("重启后继续累计", "Totals survive restart"), systemImage: "archivebox").font(.caption)
          .foregroundStyle(.secondary)
        Spacer()
        Button(tr("清空累计…", "Reset totals…")) {
          confirming.toggle()
          d.resize()
        }.controlSize(.small)
      }
      if confirming {
        VStack(alignment: .leading, spacing: 7) {
          Text(tr("清空插电和电池的累计用电？", "Reset AC and battery totals?")).font(.headline)
          Text(tr("所有小记保留，进行中的小记也会继续。", "Saved notes stay. An active note keeps running.")).font(
            .caption
          ).foregroundStyle(.secondary)
          HStack {
            Button(tr("取消", "Cancel")) {
              confirming = false
              d.resize()
            }
            Button(tr("确认清空", "Reset")) {
              confirming = false
              d.clear()
            }
          }.controlSize(.small)
        }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(
          Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
      }
      if let error = d.meter.lastSaveError { Text(error).font(.caption).foregroundStyle(.red) }
    }.padding(17).frame(width: 350).fixedSize(horizontal: false, vertical: true)
  }
  func begin() {
    let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !t.isEmpty else { return }
    adding = false
    title = ""
    d.start(t)
  }
}
