// Renders docs/media/banner.png in the app's Tokyo-night style.
// Usage: swift scripts/readme-banner.swift
import SwiftUI
import AppKit

let ink = Color(red: 0.045, green: 0.035, blue: 0.095)
let lantern = Color(red: 1.0, green: 0.67, blue: 0.38)
let neon = Color(red: 1.0, green: 0.40, blue: 0.60)
let vermilion = Color(red: 0.86, green: 0.24, blue: 0.20)
let paper = Color(red: 0.97, green: 0.94, blue: 0.89)
let muted = Color(red: 0.66, green: 0.63, blue: 0.74)
let poster = NSImage(contentsOfFile: "Resources/StarterPack/tokyo-night-alley.jpg")!

struct Banner: View {
    var body: some View {
        ZStack(alignment: .leading) {
            ink
            Image(nsImage: poster).resizable().scaledToFill().frame(width: 1600, height: 500).clipped().opacity(0.85)
            LinearGradient(stops: [.init(color: ink.opacity(0.97), location: 0), .init(color: ink.opacity(0.85), location: 0.45),
                                   .init(color: ink.opacity(0.15), location: 1)], startPoint: .leading, endPoint: .trailing)
            LinearGradient(colors: [.clear, ink.opacity(0.6)], startPoint: .top, endPoint: .bottom)
            HStack(alignment: .center, spacing: 34) {
                Text("夜").font(.custom("Hiragino Mincho ProN", size: 84)).foregroundStyle(paper)
                    .frame(width: 140, height: 140)
                    .background(vermilion, in: RoundedRectangle(cornerRadius: 22))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(paper.opacity(0.35), lineWidth: 2).padding(9))
                    .shadow(color: vermilion.opacity(0.6), radius: 30)
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Text("東京ローファイの夜").font(.custom("Hiragino Mincho ProN", size: 20)).foregroundStyle(neon)
                            .shadow(color: neon.opacity(0.8), radius: 8)
                        Rectangle().fill(neon.opacity(0.6)).frame(width: 28, height: 1.5)
                        Text("ANIMATED WALLPAPERS FOR MACOS").font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .tracking(3).foregroundStyle(lantern)
                    }
                    Text("Tokyo Lo-fi Night").font(.system(size: 86, weight: .medium, design: .serif)).foregroundStyle(paper)
                        .shadow(color: .black.opacity(0.6), radius: 14)
                    Text("Rain, neon and the last train, playing quietly behind your work.")
                        .font(.system(size: 24, design: .serif)).italic().foregroundStyle(muted)
                }
            }.padding(.leading, 90)
        }.frame(width: 1600, height: 500).clipShape(RoundedRectangle(cornerRadius: 28))
    }
}

MainActor.assumeIsolated {
    let renderer = ImageRenderer(content: Banner())
    renderer.scale = 1
    let rep = NSBitmapImageRep(cgImage: renderer.cgImage!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/media/banner.png"))
    print("Rendered docs/media/banner.png")
}
