import SwiftUI

func terabytes(_ units: UInt64) -> String {
    String(format: "%.3f TB", locale: Locale(identifier: "en_US_POSIX"), Double(units) * 512_000 / 1e12)
}

if CommandLine.arguments.contains("--check") {
    precondition(terabytes(32_140_346) == "16.456 TB")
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

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Metric(title: "Written", value: stats.map { terabytes($0.unitsWritten) } ?? "unavailable", size: 44)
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
    // Read once at launch; reopen the app for fresh numbers.
    let stats: SSDStats? = {
        var stats = SSDStats()
        return readSSDStats(&stats) == 0 ? stats : nil
    }()

    var body: some Scene {
        Window("SSD", id: "main") { ContentView(stats: stats) }
            .windowResizability(.contentSize)
    }
}

SSDHealthApp.main()
