import RadarGame
import SwiftUI

/// The menu: play, and everything around it
struct StartView: View {
    let model: AppModel
    @ScaledMetric(relativeTo: .largeTitle) private var large = 58.0
    @Environment(\.dynamicTypeSize) private var type

    /// The pictures for looking at the app are taken on a Mac and show what an iPhone shows
    private var playable: Bool { AppModel.hasCamera || Launch.snapshots != nil }

    var body: some View {
        GeometryReader { space in
            if space.size.width > space.size.height {
                HStack(spacing: 24) {
                    TableScene().frame(width: space.size.width * 0.46)
                    page(low: true, height: space.size.height)
                }
            } else {
                VStack(spacing: 0) {
                    TableScene().frame(height: space.size.height * (space.size.height < 640 ? 0.27 : space.size.height < 720 ? 0.36 : 0.45))
                    page(low: false, height: 0)
                }
            }
        }
    }

    /// `low`: on its side the phone has little height
    private func page(low: Bool, height: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: low ? 10 : 14) {
                Text("Knapp daneben")
                    .font(Theme.title(low ? large * 0.8 : large))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
                ModeChoice(preferences: model.preferences)
                Button { model.start() } label: { Text("Spielen").frame(maxWidth: .infinity) }
                    .buttonStyle(RoomButton(main: true))
                    .disabled(!playable)
                    .padding(.top, 6)
                if !playable {
                    Text("Auf diesem Gerät läuft nur die Demo, es kennt kein ARKit.")
                        .font(.footnote)
                        .foregroundStyle(Theme.amber)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 18), count: type.isAccessibilitySize ? 1 : 2), spacing: 0) {
                    MenuRow("So geht’s") { model.open(.howTo(first: false)) }
                    MenuRow("Einstellungen") { model.open(.settings) }
                    MenuRow("Protokolle") { model.open(.sessions) }
                    MenuRow("Demo") { model.start(demo: true) }
                }
                .padding(.top, 6)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 22)
            .frame(maxWidth: Theme.column)
            .frame(maxWidth: .infinity, minHeight: height)
        }
        .scrollBounceBehavior(.basedOnSize)
        .plainEdges()
    }
}

/// What is played and by how many
struct ModeChoice: View {
    @Bindable var preferences: Preferences
    var line = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Choice(label: "Spielart", options: Mode.allCases.map { .init(value: $0, name: $0.name) }, selection: preferences.mode) { preferences.mode = $0 }
            Text(preferences.mode.line + (line.isEmpty ? "" : " " + line))
                .font(.subheadline)
                .foregroundStyle(Theme.paper.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            Choice(label: "Spieler", options: ((preferences.mode == .thief ? 2 : 1)...4).map { .init(value: $0, name: $0 == 1 ? "allein" : "\($0)") },
                   selection: preferences.mode == .thief ? max(2, preferences.players) : preferences.players) { preferences.players = $0 }
        }
    }
}
