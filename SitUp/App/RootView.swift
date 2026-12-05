import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: SitViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("首页", systemImage: "timer") }
            HistoryView()
                .tabItem { Label("记录", systemImage: "chart.bar.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
        .task {
            model.sceneActivated()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                model.sceneActivated()
            }
        }
        .sheet(isPresented: $model.isOnboardingPresented) {
            OnboardingView()
        }
    }
}
