import SwiftUI

func terabytes(_ units: UInt64) -> String {
    String(format: "%.3f TB", locale: Locale(identifier: "en_US_POSIX"), Double(units) * 512_000 / 1e12)
}

struct Sample: Codable {
    let date: Date
    let units: UInt64
}

/// Keeps the first reading of each day. The first element is the baseline: the newest one at least a week old, or the oldest there is.
// shortcut: the drive is not identified, store its serial if one Mac account ever switches between drives
func updated(_ history: [Sample], with now: Sample) -> [Sample] {
    var history = history.filter { $0.date <= now.date }
    if let last = history.last, last.units > now.units { history = [] } // the counter went backwards: another drive
    if history.last.map({ !Calendar.current.isDate($0.date, inSameDayAs: now.date) }) ?? true { history.append(now) }
    if let baseline = history.lastIndex(where: { $0.date <= now.date - 7 * 86_400 }) { history.removeFirst(baseline) }
    return history
}

/// "+38.0 GB since Dec 20 at 5:46 PM", or nil on the first run.
func change(from baseline: Sample, to now: Sample) -> String? {
    guard baseline.date < now.date else { return nil }
    let gigabytes = String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), Double(now.units - baseline.units) * 512_000 / 1e9)
    let since = baseline.date.formatted(.dateTime.month().day().hour().minute().locale(Locale(identifier: "en_US")))
    return "+\(gigabytes) GB since \(since)"
}

/// What the drive itself reports as wrong, empty if nothing. Warning bits are from the NVMe SMART log.
func problems(_ stats: SSDStats) -> [String] {
    let warnings = ["Spare blocks are running out", "Temperature is out of range", "Reliability is degraded",
                    "Drive is read-only", "Backup power has failed"]
    var found = warnings.indices.filter { stats.criticalWarning & (1 << $0) != 0 }.map { warnings[$0] }
    if stats.criticalWarning >> warnings.count != 0 { found.append("Drive reports a critical warning") }
    if stats.mediaErrors > 0 { found.append("Media errors: \(stats.mediaErrors)") }
    return found
}

func errorText(_ err: Int32) -> String {
    "SMART error: 0x\(String(UInt32(bitPattern: err), radix: 16))"
}

if CommandLine.arguments.contains("--check") {
    precondition(terabytes(32_140_346) == "16.456 TB")

    let start = Date(timeIntervalSince1970: 1_800_000_000)
    func sample(_ day: Double, _ units: UInt64) -> Sample { Sample(date: start + day * 86_400, units: units) }
    var history = updated([], with: sample(0, 1_000))
    precondition(change(from: history[0], to: sample(0, 1_000)) == nil)
    history = updated(history, with: sample(0.0001, 76_000)) // reopening keeps the baseline
    precondition(history.map(\.units) == [1_000])
    precondition(change(from: history[0], to: sample(0.0001, 76_000))!.hasPrefix("+38.4 GB since "))
    for day in 1...10 { history = updated(history, with: sample(Double(day), 76_000 + UInt64(day))) }
    precondition(history.map(\.units) == Array(76_003...76_010))
    precondition(updated(history, with: sample(11, 5)).map(\.units) == [5])

    precondition(problems(SSDStats()).isEmpty)
    precondition(problems(SSDStats(unitsRead: 0, unitsWritten: 0, mediaErrors: 2, percentUsed: 0, criticalWarning: 0b10_1000))
        == ["Drive is read-only", "Drive reports a critical warning", "Media errors: 2"])

    var stats = SSDStats()
    let err = readSSDStats(&stats)
    guard err == 0 else {
        print(errorText(err))
        exit(1)
    }
    print("read \(stats.unitsRead) = \(terabytes(stats.unitsRead))")
    print("written \(stats.unitsWritten) = \(terabytes(stats.unitsWritten))")
    print("used \(stats.percentUsed)%")
    print("problems: \(problems(stats).isEmpty ? "none" : problems(stats).joined(separator: ", "))")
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
    let stats: SSDStats
    let change: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Metric(title: "Written", value: terabytes(stats.unitsWritten), size: 44)
                if let change {
                    Text(change).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                }
            }
            Divider()
            HStack {
                Metric(title: "Read", value: terabytes(stats.unitsRead))
                Spacer()
                Metric(title: "Wear", value: "\(stats.percentUsed)%")
            }
            Divider()
            VStack(alignment: .leading, spacing: 4) {
                let problems = problems(stats)
                if problems.isEmpty {
                    Label("No problems reported", systemImage: "checkmark.circle.fill").foregroundStyle(.secondary)
                }
                ForEach(problems, id: \.self) {
                    Label($0, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                }
            }
            .font(.callout)
        }
    }
}

struct ErrorView: View {
    let err: Int32

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("Couldn't read the SSD", systemImage: "exclamationmark.triangle.fill").font(.headline)
            Text(errorText(err)).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SSDHealthApp: App {
    let stats: SSDStats
    let err: Int32
    let change: String?

    // Read once at launch; reopen the app for fresh numbers.
    init() {
        var stats = SSDStats()
        err = readSSDStats(&stats)
        self.stats = stats
        guard err == 0 else {
            change = nil
            return
        }
        let defaults = UserDefaults.standard
        let now = Sample(date: .now, units: stats.unitsWritten)
        var history = defaults.data(forKey: "history").flatMap { try? JSONDecoder().decode([Sample].self, from: $0) } ?? []
        // Version 1.0 kept only the last launch.
        if history.isEmpty, let units = UInt64(exactly: defaults.integer(forKey: "lastWritten")), units > 0 {
            history = [Sample(date: Date(timeIntervalSince1970: defaults.double(forKey: "lastOpened")), units: units)]
        }
        history = updated(history, with: now)
        change = SSDHealth.change(from: history[0], to: now)
        defaults.set(try? JSONEncoder().encode(history), forKey: "history")
    }

    var body: some Scene {
        Window("SSD", id: "main") {
            Group {
                if err == 0 { ContentView(stats: stats, change: change) } else { ErrorView(err: err) }
            }
            .padding(.horizontal, 28)
            .padding(.top, 20)
            .padding(.bottom, 28)
            .frame(width: 320)
        }
        .windowResizability(.contentSize)
    }
}

SSDHealthApp.main()
