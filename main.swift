import SwiftUI

func terabytes(_ units: UInt64) -> String {
    String(format: "%.3f TB", locale: Locale(identifier: "en_US_POSIX"), Double(units) * 512_000 / 1e12)
}

/// "+38.0 GB since Dec 20 at 5:46 PM", or nil on the first run or if the counter went backwards (another drive).
// shortcut: the drive is not identified, store its serial if one Mac account ever switches between drives
func sinceLast(from last: Int, at date: Date, to now: UInt64) -> String? {
    guard last > 0, last <= now else { return nil }
    let gigabytes = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), Double(now - UInt64(last)) * 512_000 / 1e9)
    let since = date.formatted(.dateTime.month().day().hour().minute().locale(Locale(identifier: "en_US")))
    return "+\(gigabytes) GB since \(since)"
}

if CommandLine.arguments.contains("--check") {
    precondition(terabytes(32_140_346) == "16.456 TB")
    precondition(sinceLast(from: 0, at: .now, to: 5) == nil)
    precondition(sinceLast(from: 6, at: .now, to: 5) == nil)
    precondition(sinceLast(from: 1_000, at: .now, to: 76_000)!.hasPrefix("+38.4 GB since "))
    var stats = SSDStats()
    let err = readSSDStats(&stats)
    guard err == 0 else {
        print("SMART error: 0x\(String(UInt32(bitPattern: err), radix: 16))")
        exit(1)
    }
    print("read \(stats.unitsRead) = \(terabytes(stats.unitsRead))")
    print("written \(stats.unitsWritten) = \(terabytes(stats.unitsWritten))")
    print("used \(stats.percentUsed)%")
    exit(0)
}

struct Metric: View {
    let title: String
    let value: String
    var size: CGFloat = 20

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.callout).foregroundStyle(.secondary)
            Text(value).font(.system(size: size, weight: .medium, design: .rounded)).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

struct ContentView: View {
    let stats: SSDStats?
    let change: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Metric(title: "Written", value: stats.map { terabytes($0.unitsWritten) } ?? "unavailable", size: 44)
                if let change {
                    Text(change).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                }
            }
            Divider()
            HStack {
                Metric(title: "Read", value: stats.map { terabytes($0.unitsRead) } ?? "unavailable")
                Spacer()
                Metric(title: "Wear", value: stats.map { "\($0.percentUsed)%" } ?? "unavailable")
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 20)
        .padding(.bottom, 28)
        .frame(width: 320)
    }
}

struct SSDHealthApp: App {
    let stats: SSDStats?
    let change: String?

    // Read once at launch; reopen the app for fresh numbers.
    init() {
        var stats = SSDStats()
        guard readSSDStats(&stats) == 0 else {
            self.stats = nil
            change = nil
            return
        }
        self.stats = stats
        let defaults = UserDefaults.standard
        change = sinceLast(from: defaults.integer(forKey: "lastWritten"),
                           at: Date(timeIntervalSince1970: defaults.double(forKey: "lastOpened")),
                           to: stats.unitsWritten)
        defaults.set(Int(stats.unitsWritten), forKey: "lastWritten")
        defaults.set(Date.now.timeIntervalSince1970, forKey: "lastOpened")
    }

    var body: some Scene {
        Window("SSD", id: "main") { ContentView(stats: stats, change: change) }
            .windowResizability(.contentSize)
    }
}

SSDHealthApp.main()
