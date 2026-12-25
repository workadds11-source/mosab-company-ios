import SwiftUI

@main
struct MosabCompanyApp: App {
    @StateObject private var store = CompanyStore()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .tint(Theme.gold)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: CompanyStore
    var body: some View {
        TabView {
            OfficeView()
                .tabItem { Label("الشركة", systemImage:"building.2.fill") }
            DepartmentsView()
                .tabItem { Label("الأقسام", systemImage:"square.grid.2x2.fill") }
            TasksView()
                .tabItem { Label("المهام", systemImage:"checklist") }
            SettingsView()
                .tabItem { Label("الإعدادات", systemImage:"gearshape.fill") }
        }
        .task { await store.syncLoop() }
    }
}
