import AppKit
import Darwin
import IOKit.ps
import SwiftUI

final class App: NSObject, NSApplicationDelegate, NSPopoverDelegate {
  let meter: EnergyMeter
  let display: Display
  let pop = NSPopover()
  var item: NSStatusItem!
  var timer: Timer?
  var signalSource: DispatchSourceSignal?
  var powerEvents: CFRunLoopSource?
  var sleeping = false
  var monitors: [Any] = []
  var lastText = "", lastIcon = ""
  let qa: Bool
  init(test: Bool) {
    qa = test
    meter =
      test
      ? EnergyMeter(
        fileURL: URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true).appendingPathComponent(
          "PowerMeter-QA-" + UUID().uuidString
        ).appendingPathComponent("state.json")) : EnergyMeter()
    display = Display(meter)
    super.init()
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    if let b = item.button {
      b.target = self
      b.action = #selector(toggle(_:))
      b.sendAction(on: [.leftMouseUp, .rightMouseUp])
      b.imagePosition = .imageLeading
      b.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
      b.setAccessibilityLabel(tr("电耗表", "Power Meter"))
    }
    pop.behavior = .applicationDefined
    pop.animates = false
    pop.delegate = self
    display.sync = { [weak self] in self?.sample() }
    display.resize = { [weak self] in DispatchQueue.main.async { self?.fit() } }
    let nc = NSWorkspace.shared.notificationCenter
    nc.addObserver(
      self, selector: #selector(sleepNow), name: NSWorkspace.willSleepNotification, object: nil)
    nc.addObserver(
      self, selector: #selector(wakeNow), name: NSWorkspace.didWakeNotification, object: nil)
    powerEvents = IOPSNotificationCreateRunLoopSource(
      { ptr in
        if let p = ptr { Unmanaged<App>.fromOpaque(p).takeUnretainedValue().sample() }
      }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()
    if let rs = powerEvents { CFRunLoopAddSource(CFRunLoopGetMain(), rs, .commonModes) }
    let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.sample() }
    t.tolerance = 0.1
    timer = t
    RunLoop.main.add(t, forMode: .common)
    signal(SIGTERM, SIG_IGN)
    let sig = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
    sig.setEventHandler { NSApp.terminate(nil) }
    sig.resume()
    signalSource = sig
    sample()
    if qa { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.verifyUI() } }
  }
  func sample(opening: Bool = false) {
    guard !sleeping else { return }
    let oldWarning = (display.watts == nil || display.source == nil)
    let oldError = meter.lastSaveError
    let raw = mp_supply()
    let watts = mp_system_watts()
    let source: MeterSource? = raw == 1 ? .ac : raw == 0 ? .battery : nil
    if pop.isShown || opening {
      display.fans = (0..<2).compactMap { i -> String? in
        let rpm = mp_fan_rpm(UInt32(i))
        return rpm.isFinite
          ? tr("风扇 \(i+1)  \(Int(rpm.rounded())) 转/分", "Fan \(i+1)  \(Int(rpm.rounded())) rpm")
          : nil
      }.joined(separator: "   ·   ")
    }
    display.sampledAt = Date()
    display.source = source
    display.watts = watts.isFinite ? watts : nil
    meter.record(source: source, watts: display.watts)
    let txt = display.watts.map { String(format: " %.1f W", $0) } ?? " — W"
    let icon =
      source == .ac ? "powerplug" : source == .battery ? "battery.75" : "questionmark.circle"
    if lastText != txt {
      item.button?.title = txt
      lastText = txt
    }
    if lastIcon != icon {
      item.button?.image = NSImage(
        systemSymbolName: icon,
        accessibilityDescription: source == .ac
          ? tr("插电", "AC power") : source == .battery ? tr("电池", "Battery") : tr("未知", "Unknown"))
      lastIcon = icon
    }
    if pop.isShown {
      display.revision += 1
      if oldWarning != (display.watts == nil || display.source == nil)
        || oldError != meter.lastSaveError
      {
        fit()
      }
    }
  }
  @objc func sleepNow() {
    sample()
    sleeping = true
    meter.breakContinuity()
    mp_close()
  }
  @objc func wakeNow() {
    meter.breakContinuity()
    sleeping = false
    sample()
  }
  func applicationWillTerminate(_ n: Notification) {
    sample()
    meter.breakContinuity()
    timer?.invalidate()
    mp_close()
  }
  func fit() {
    guard let view = pop.contentViewController?.view else { return }
    let h = view.fittingSize.height
    if h.isFinite && h > 80 { pop.contentSize = NSSize(width: 350, height: ceil(h)) }
  }
  @objc func changeLanguage(_ sender: NSMenuItem) {
    guard let mode = sender.representedObject as? String else { return }
    Language.mode = mode
    UserDefaults.standard.set(mode, forKey: "menuLanguage")
    lastIcon = ""
    item.button?.setAccessibilityLabel(tr("电耗表", "Power Meter"))
    sample()
  }
  @objc func toggle(_ sender: Any?) {
    guard let b = item.button else { return }
    if NSApp.currentEvent?.type == .rightMouseUp {
      pop.performClose(nil)
      let m = NSMenu()
      for (mode, label) in [
        ("auto", tr("跟随系统", "System language")), ("zh", "简体中文"), ("en", "English"),
      ] {
        let option = NSMenuItem(
          title: label, action: #selector(changeLanguage(_:)), keyEquivalent: "")
        option.target = self
        option.representedObject = mode
        option.state = Language.mode == mode ? .on : .off
        m.addItem(option)
      }
      m.addItem(.separator())
      let q = m.addItem(
        withTitle: tr("退出电耗表", "Quit Power Meter"), action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "")
      q.target = NSApp
      m.popUp(positioning: nil, at: NSPoint(x: 0, y: b.bounds.minY), in: b)
      return
    }
    if pop.isShown {
      pop.performClose(nil)
      return
    }
    sample(opening: true)
    let host = NSHostingController(rootView: Panel(d: display))
    pop.contentViewController = host
    fit()
    pop.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
    if let m = NSEvent.addGlobalMonitorForEvents(
      matching: [.leftMouseDown, .rightMouseDown],
      handler: { [weak self] _ in
        guard let self, let b = self.item.button, let w = b.window else { return }
        if !NSPointInRect(NSEvent.mouseLocation, w.convertToScreen(b.convert(b.bounds, to: nil))) {
          self.pop.performClose(nil)
        }
      })
    {
      monitors.append(m)
    }
    if let m = NSEvent.addLocalMonitorForEvents(
      matching: .keyDown,
      handler: { [weak self] ev in
        if ev.keyCode == 53 {
          self?.pop.performClose(nil)
          return nil
        }
        return ev
      })
    {
      monitors.append(m)
    }
    NSApp.activate(ignoringOtherApps: true)
    pop.contentViewController?.view.window?.makeKey()
  }
  func popoverDidClose(_ notification: Notification) {
    for m in monitors { NSEvent.removeMonitor(m) }
    monitors.removeAll()
    pop.contentViewController = nil
  }
  func verifyUI() {
    guard let b = item.button, b.window != nil else { exit(2) }
    b.performClick(nil)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
      guard self.pop.isShown, let v = self.pop.contentViewController?.view, v.bounds.height > 200
      else { exit(3) }
      guard self.display.watts != nil, self.display.source != nil else { exit(6) }
      if let k = CommandLine.arguments.firstIndex(of: "--ui-check"),
        k + 1 < CommandLine.arguments.count,
        let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)
      {
        v.cacheDisplay(in: v.bounds, to: rep)
        let image = NSImage(size: v.bounds.size)
        image.lockFocus()
        let dark = v.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        NSColor(white: dark ? 0.16 : 0.96, alpha: 1).setFill()
        v.bounds.fill()
        let layer = NSImage(size: v.bounds.size)
        layer.addRepresentation(rep)
        layer.draw(in: v.bounds, from: .zero, operation: .sourceOver, fraction: 1)
        image.unlockFocus()
        if let data = image.tiffRepresentation, !CommandLine.arguments[k + 1].hasPrefix("--") {
          try? NSBitmapImageRep(data: data)?.representation(using: .png, properties: [:])?.write(
            to: URL(fileURLWithPath: CommandLine.arguments[k + 1]))
        }
      }
      let startRevision = self.display.revision
      let initial = self.meter.totals.acWh + self.meter.totals.batteryWh
      DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) {
        let gained = self.meter.totals.acWh + self.meter.totals.batteryWh - initial
        guard self.display.revision - startRevision >= 3, gained > 0, self.pop.isShown else {
          exit(7)
        }
        print(
          "Live popover refreshes", self.display.revision - startRevision, "added",
          displayedKWh(gained), "kWh")
        let bounds = v.bounds
        print(
          "Native popover \(bounds.size), menu \(self.lastText), source \(String(describing:self.display.source))"
        )
        self.display.start(tr("测试记录", "Test note"))
        self.display.finish()
        self.display.clear()
        guard self.meter.notes.count == 1, EnergyMeter(fileURL: self.meter.fileURL).notes.count == 1
        else { exit(4) }
        b.performClick(nil)
        guard !self.pop.isShown else { exit(5) }
        print("PASS status button opens and closes real popover; note and reset preserve history.")
        NSApp.terminate(nil)
      }
    }
  }
}
if CommandLine.arguments.contains("--ui-check") {
  if CommandLine.arguments.contains("--english") { Language.mode = "en" }
  if CommandLine.arguments.contains("--chinese") { Language.mode = "zh" }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = App(test: CommandLine.arguments.contains("--ui-check"))
app.delegate = delegate
app.run()
