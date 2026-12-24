import SwiftUI
#if os(iOS)
import AVFAudio
#endif

// Remi Studio for iPhone, iPad and Mac: the page of web/remi, which lies inside the app, full screen. No internet is needed.
// Studio.swift holds the web view, Pages.swift hands it the files, Bridge.js speaks with it.
@main
struct RemiStudioApp: App {
    init() {
        #if os(iOS)
        // A game is heard also when the switch at the side says silent, as in a film or music app. For the other way: .ambient, and take the audioSession line out of Bridge.js.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        #endif
    }

    #if os(iOS)
    var body: some Scene {
        WindowGroup {
            StudioView()
                .ignoresSafeArea() // the page keeps clear of the notch and the corners by itself
                .persistentSystemOverlays(.hidden)
                .defersSystemGestures(on: .bottom) // a thumb at the lower edge plays, it doesn't leave the app
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in Studio.shared.lighten() }
        }
    }
    #else
    var body: some Scene {
        Window("Remi Studio Small", id: "studio") {
            StudioView().frame(minWidth: 380, minHeight: 520)
        }
        .defaultSize(width: 1360, height: 860)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Game") { Studio.shared.press("new") }.keyboardShortcut("n")
                Button("Open a Game…") { Studio.shared.open("keep") }.keyboardShortcut("o")
                Button("Save, Share, Take Along…") { Studio.shared.open("keep") }.keyboardShortcut("s")
                Button("Play") { Studio.shared.press("play") }.keyboardShortcut(.return)
            }
        }
    }
    #endif
}
