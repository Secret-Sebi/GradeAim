import SwiftUI

struct ContentView: View {
    let colors: [Color] = [.blue, .red, .green, .yellow]

    @State private var currentIndex = 0

    var body: some View {
        ZStack {
            colors[currentIndex]
                .ignoresSafeArea()

            Button("HIER KLICKEN") {
                var nextIndex = Int.random(in: 0..<colors.count)
                while nextIndex == currentIndex {
                    nextIndex = Int.random(in: 0..<colors.count)
                }
                currentIndex = nextIndex
            }
            .font(.title.bold())
            .foregroundColor(.black)
            .frame(width: 300, height: 120)
            .background(Color.white)
            .cornerRadius(16)
            .buttonStyle(.plain)
        }
    }
}
