import SwiftUI
import KLFormsCore

struct RootView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        ZStack(alignment: .bottom) {
            NavigationStack {
                HomeView()
                    .navigationDestination(isPresented: Binding(get: { m.form != nil }, set: { if !$0 { m.closeForm() } })) { FormScreen() }
            }
            if let t = m.toastText {
                Text(t).font(.callout).foregroundColor(.white).padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Color.black.opacity(0.85)).clipShape(Capsule()).padding(.bottom, 70).transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: m.toastText)
    }
}
