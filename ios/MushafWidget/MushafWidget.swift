import AppIntents
import CoreText
import SwiftUI
import WidgetKit

// Home screen widget: reads the Quran from the last page, one screen (part)
// at a time, with "next" and "previous" buttons (iOS 17+). Tapping it opens
// the app at the same page.
//
// Shares its place with the app through App Group defaults; the app reaches
// them from AppDelegate (see lib/core/services/home_screen_widget.dart).

/// The App Group as it was signed. SideStore and AltStore add the team's id
/// to its name; the profile they put in the bundle has the name they used.
private func signedAppGroup() -> String {
  let base = "group.com.quran.reader.quranApp"
  guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
        let data = try? Data(contentsOf: url),
        let profile = String(data: data, encoding: .isoLatin1),
        let found = profile.range(
          of: "group\\.com\\.quran\\.reader\\.quranApp[A-Za-z0-9.-]*",
          options: [.regularExpression, .caseInsensitive])
  else { return base }
  return String(profile[found])
}

private enum Shared {
  static let group = signedAppGroup()
  static let pageKey = "page"
  static let partKey = "part"
  static let movedAtKey = "movedAt"

  static var defaults: UserDefaults? { UserDefaults(suiteName: group) }

  static var page: Int {
    let raw = (defaults?.object(forKey: pageKey) as? NSNumber)?.intValue ?? 1
    return min(max(raw, 1), MushafPages.total)
  }

  static var part: Int {
    (defaults?.object(forKey: partKey) as? NSNumber)?.intValue ?? 0
  }

  static func move(by step: Int) {
    var page = Shared.page
    var part = Shared.part + step
    let count = MushafPages.page(page)?.p.count ?? 1
    if part >= count {
      if page < MushafPages.total { page += 1; part = 0 } else { part = count - 1 }
    } else if part < 0 {
      if page > 1 {
        page -= 1
        part = (MushafPages.page(page)?.p.count ?? 1) - 1
      } else { part = 0 }
    }
    defaults?.set(page, forKey: pageKey)
    defaults?.set(part, forKey: partKey)
    defaults?.set(Int64(Date().timeIntervalSince1970 * 1000), forKey: movedAtKey)
  }
}

/// The widget's Quran text, from the app's assets/widget/pages.jsonl.
enum MushafPages {
  static let total = 604

  struct Part: Decodable {
    let h: String?
    let b: Int?
    let x: String
  }

  struct Page: Decodable {
    let t: String
    let j: Int
    let p: [Part]
  }

  /// The Flutter assets live in the app bundle, two folders above this
  /// extension (Runner.app/PlugIns/MushafWidgetExtension.appex).
  private static func asset(_ path: String) -> URL {
    Bundle.main.bundleURL
      .deletingLastPathComponent()
      .deletingLastPathComponent()
      .appendingPathComponent("Frameworks/App.framework/flutter_assets/\(path)")
  }

  private static var fileURL: URL { asset("assets/widget/pages.jsonl") }

  /// The King Fahd Complex font that comes with the app. The phone's own font
  /// misplaces some marks of the Quran text (a second shadda in "لِلَّهِ").
  private static let fontName: String? = {
    let url = asset("packages/qcf_quran_lite/assets/fonts/uthmanic_hafs.ttf")
    guard let found = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL)
            as? [CTFontDescriptor],
          let name = found.first.flatMap({
            CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) as? String
          })
    else { return nil }
    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    return name
  }()

  static func font(size: CGFloat) -> Font {
    fontName.map { .custom($0, fixedSize: size) } ?? .system(size: size)
  }

  /// The font draws verse numbers as ornaments, so they need no brackets.
  /// Other fonts need the standard signs for three tanweens.
  static func display(_ text: String) -> String {
    guard fontName != nil else {
      return text
        .replacingOccurrences(of: "\u{0657}", with: "\u{064B}", options: .literal)
        .replacingOccurrences(of: "\u{065E}", with: "\u{064C}", options: .literal)
        .replacingOccurrences(of: "\u{0656}", with: "\u{064D}", options: .literal)
    }
    return text.filter { $0 != "\u{FD3E}" && $0 != "\u{FD3F}" }
  }

  static func page(_ number: Int) -> Page? {
    guard let data = try? Data(contentsOf: fileURL, options: .mappedIfSafe) else { return nil }
    var line = 1
    var start = data.startIndex
    for index in data.indices where data[index] == 0x0A {
      if line == number {
        return try? JSONDecoder().decode(Page.self, from: data[start..<index])
      }
      line += 1
      start = data.index(after: index)
    }
    return nil
  }
}

@available(iOS 17.0, *)
struct NextPartIntent: AppIntent {
  static var title: LocalizedStringResource = "التالي"
  func perform() async throws -> some IntentResult {
    Shared.move(by: 1)
    return .result()
  }
}

@available(iOS 17.0, *)
struct PreviousPartIntent: AppIntent {
  static var title: LocalizedStringResource = "السابق"
  func perform() async throws -> some IntentResult {
    Shared.move(by: -1)
    return .result()
  }
}

struct MushafEntry: TimelineEntry {
  let date: Date
  let pageNumber: Int
  let partIndex: Int
  let page: MushafPages.Page?
}

struct MushafProvider: TimelineProvider {
  func placeholder(in context: Context) -> MushafEntry { entry() }

  func getSnapshot(in context: Context, completion: @escaping (MushafEntry) -> Void) {
    completion(entry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<MushafEntry>) -> Void) {
    completion(Timeline(entries: [entry()], policy: .never))
  }

  private func entry() -> MushafEntry {
    let number = Shared.page
    let page = MushafPages.page(number)
    let part = min(max(Shared.part, 0), max((page?.p.count ?? 1) - 1, 0))
    return MushafEntry(date: Date(), pageNumber: number, partIndex: part, page: page)
  }
}

private enum Palette {
  static let background = Color(red: 0xEF / 255, green: 0xEB / 255, blue: 0xE3 / 255)
  static let text = Color(red: 0x11 / 255, green: 0x11 / 255, blue: 0x11 / 255)
  static let muted = Color(red: 0x3D / 255, green: 0x3A / 255, blue: 0x35 / 255)
  static let brown = Color(red: 0x4A / 255, green: 0x3B / 255, blue: 0x28 / 255)
  static let gold = Color(red: 0xB8 / 255, green: 0x95 / 255, blue: 0x5A / 255)
  static let soft = Color(red: 0xF3 / 255, green: 0xEE / 255, blue: 0xE2 / 255)
  static let accent = Color(red: 0xA8 / 255, green: 0x32 / 255, blue: 0x2D / 255)
}

private func arabic(_ n: Int) -> String {
  let digits = Array("٠١٢٣٤٥٦٧٨٩")
  return String(String(n).map { c in c.wholeNumberValue.map { digits[$0] } ?? c })
}

struct MushafWidgetView: View {
  let entry: MushafEntry

  var body: some View {
    let page = entry.page
    let part = page?.p[entry.partIndex]
    let count = page?.p.count ?? 1
    VStack(spacing: 6) {
      VStack(spacing: 0) {
        Text(page?.t ?? "مصحف البِرّ")
          .font(.system(size: 17, weight: .bold))
          .foregroundColor(Palette.accent)
          .lineLimit(1)
        Text("صفحة \(arabic(entry.pageNumber)) • الجزء \(arabic(page?.j ?? 1))"
          + (count > 1 ? "  (\(arabic(entry.partIndex + 1))/\(arabic(count)))" : ""))
          .font(.system(size: 13))
          .foregroundColor(Palette.muted)
          .lineLimit(1)
      }

      if let header = part?.h {
        Text(header)
          .font(.system(size: 17, weight: .bold))
          .foregroundColor(Palette.brown)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 2)
          .background(RoundedRectangle(cornerRadius: 8).fill(Palette.soft))
          .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.gold, lineWidth: 1))
      }
      if part?.b == 1 {
        Text("بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ")
          .font(MushafPages.font(size: 20))
          .foregroundColor(Palette.text)
      }

      Text(part.map { MushafPages.display($0.x) } ?? "افتح التطبيق مرة واحدة لتظهر الصفحة هنا")
        .font(MushafPages.font(size: 24))
        .lineSpacing(6)
        .minimumScaleFactor(0.6)
        .multilineTextAlignment(.center)
        .foregroundColor(Palette.text)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

      if #available(iOSApplicationExtension 17.0, *) {
        HStack(spacing: 10) {
          Button(intent: PreviousPartIntent()) {
            Text("→ السابق")
              .font(.system(size: 17, weight: .bold))
              .foregroundColor(Palette.brown)
              .frame(maxWidth: .infinity, minHeight: 44)
              .background(RoundedRectangle(cornerRadius: 14).stroke(Palette.gold, lineWidth: 2))
          }
          .buttonStyle(.plain)
          .opacity(entry.pageNumber == 1 && entry.partIndex == 0 ? 0 : 1)

          Button(intent: NextPartIntent()) {
            Text("التالي ←")
              .font(.system(size: 17, weight: .bold))
              .foregroundColor(.white)
              .frame(maxWidth: .infinity, minHeight: 44)
              .background(RoundedRectangle(cornerRadius: 14).fill(Palette.brown))
          }
          .buttonStyle(.plain)
          .opacity(entry.pageNumber == MushafPages.total && entry.partIndex == count - 1 ? 0 : 1)
        }
      }
    }
    .environment(\.layoutDirection, .rightToLeft)
  }
}

struct MushafWidget: Widget {
  let kind = "MushafWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: MushafProvider()) { entry in
      if #available(iOSApplicationExtension 17.0, *) {
        MushafWidgetView(entry: entry)
          .containerBackground(Palette.background, for: .widget)
      } else {
        MushafWidgetView(entry: entry)
          .padding()
          .background(Palette.background)
      }
    }
    .configurationDisplayName("أكمل القراءة")
    .description("اقرأ القرآن من الشاشة الرئيسية من آخر صفحة وقفت عندها")
    .supportedFamilies([.systemLarge])
  }
}

@main
struct MushafWidgetBundle: WidgetBundle {
  var body: some Widget {
    MushafWidget()
  }
}
