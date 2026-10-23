import SwiftUI

struct SplashView: View {
    @State private var navigateToApp = false

    var body: some View {
        if navigateToApp {
            ContentView() // 🚪 Moves into main app
        } else {
            ZStack {
                Color.blue.opacity(0.1).ignoresSafeArea()

                VStack(spacing: 20) {
                    Image(systemName: "leaf.arrow.circlepath")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 80, height: 80)
                        .foregroundColor(.green)

                    Text("Resilient Roots")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Helping communities recover, one step at a time.")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    Button(action: {
                        navigateToApp = true
                    }) {
                        Text("Continue")
                            .foregroundColor(.white)
                            .padding(.horizontal, 40)
                            .padding(.vertical, 12)
                            .background(Color.blue)
                            .cornerRadius(12)
                    }
                    .padding(.top, 20)
                }
            }
        }
    }
}
