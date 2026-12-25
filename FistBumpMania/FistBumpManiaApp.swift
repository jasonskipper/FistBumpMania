import SwiftUI
import SpriteKit

@main
struct FistBumpManiaApp: App {
    init() { Audio.prepare() }

    var body: some Scene {
        WindowGroup {
            GameView()
                .ignoresSafeArea()
                .statusBarHidden()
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
