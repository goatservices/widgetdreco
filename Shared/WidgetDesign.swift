import AppIntents
import SwiftUI

enum DrecoStyle: String, AppEnum {
    case clock
    case calendar

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "İçerik"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .clock: "Saat",
        .calendar: "Takvim"
    ]
}

enum DrecoTheme: String, CaseIterable, AppEnum {
    case night
    case lilac
    case mint

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tema"
    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .night: "Gece",
        .lilac: "Leylak",
        .mint: "Nane"
    ]

    var name: String {
        switch self {
        case .night: "Gece"
        case .lilac: "Leylak"
        case .mint: "Nane"
        }
    }

    var background: Color {
        switch self {
        case .night: .black
        case .lilac: Color(red: 0.87, green: 0.81, blue: 0.98)
        case .mint: Color(red: 0.74, green: 0.91, blue: 0.84)
        }
    }

    var foreground: Color {
        self == .night ? .white : Color(red: 0.12, green: 0.14, blue: 0.21)
    }
}

struct DrecoFace: View {
    let date: Date
    let style: DrecoStyle
    let theme: DrecoTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(date, format: .dateTime.weekday(.wide))
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(theme.foreground.opacity(0.1), in: Capsule())
                .overlay { Capsule().strokeBorder(theme.foreground.opacity(0.2)) }
            Group {
                switch style {
                case .clock:
                    Text(date, format: .dateTime.hour().minute())
                        .monospacedDigit()
                case .calendar:
                    Text(date, format: .dateTime.day())
                }
            }
            .font(.system(size: 48, weight: .light, design: .rounded))
            Text(date, format: style == .clock ? .dateTime.day().month(.wide) : .dateTime.month(.wide))
                .font(.subheadline)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.55)
        .foregroundStyle(theme.foreground)
        .environment(\.locale, Locale(identifier: "tr_TR"))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
