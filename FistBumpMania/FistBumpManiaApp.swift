import SwiftUI
import SpriteKit

@main
struct FistBumpManiaApp: App {
    @Environment(\.scenePhase) private var scenePhase

    init() { Audio.prepare() }

    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea()
                .statusBarHidden()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Audio.refreshMusic() }   // iOS pauses it in the background
        }
    }
}

struct GameView: View {
    @State private var scene: MenuScene = MenuScene(size: .zero)

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
    }
}
