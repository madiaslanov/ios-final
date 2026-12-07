import SwiftUI
import UIKit

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: AppTab = .map
    @State private var showSplash = true
    @State private var photoModel = PhotoModel()
    @State private var batyrModel = BatyrHomeModel()
    @State private var mapModel = MapModel()

    private var navHeight: CGFloat {
        UIScreen.main.bounds.height >= 850 ? 109 : 80
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $tab) {
                PhotoScreen(model: photoModel)
                    .tag(AppTab.photo)
                BatyrHomeView(model: batyrModel)
                    .tag(AppTab.batyr)
                MapScreen(model: mapModel)
                    .tag(AppTab.map)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .padding(.bottom, navHeight)
            .animation(.easeInOut(duration: 0.25), value: tab)

            BottomNavBar(height: navHeight, selection: tab, language: settings.language) { next in
                tab = next
            }
            .zIndex(10)
            .background(BatyrPalette.gold)

            if showSplash {
                SplashView()
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onOpenURL(perform: open)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task {
                await batyrModel.refreshCredits(language: settings.language, initData: settings.telegramInitData)
            }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(1300))
            withAnimation(.easeOut(duration: 0.5)) {
                showSplash = false
            }
        }
    }

    private func open(_ url: URL) {
        let value = url.host ?? url.lastPathComponent
        if value == "generatePhoto" {
            tab = .photo
        } else if value == "mapOfBatyrs" {
            tab = .map
        }
    }
}

#Preview {
    RootView()
        .environment(AppSettings())
}
