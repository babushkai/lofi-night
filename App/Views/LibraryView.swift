import SwiftUI
import AVKit
import CoreImage
import LofiCore

private let ink = Color(red: 0.045, green: 0.035, blue: 0.095)
private let panel = Color(red: 0.09, green: 0.07, blue: 0.15)
private let lantern = Color(red: 1.0, green: 0.67, blue: 0.38)
private let neon = Color(red: 1.0, green: 0.40, blue: 0.60)
private let vermilion = Color(red: 0.86, green: 0.24, blue: 0.20)
private let paper = Color(red: 0.97, green: 0.94, blue: 0.89)
private let muted = Color(red: 0.66, green: 0.63, blue: 0.74)
private let hairline = Color.white.opacity(0.09)
private func mincho(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: .serif) }
private func kanji(_ size: CGFloat) -> Font { .custom("Hiragino Mincho ProN", size: size) }

struct LibraryView: View {
    @ObservedObject var controller: AppController
    @ObservedObject var store: LibraryStore
    @State private var page = CommandLine.arguments.contains("--preferences-preview") ? "Preferences" : "Library"
    @State private var search = ""
    @State private var removing: LofiCore.Scene?
    @State private var renaming: LofiCore.Scene?
    @State private var newTitle = ""
    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(hairline).frame(width: 1)
            Group {
                if CommandLine.arguments.contains("--render-preview") {
                    Color.clear.overlay(alignment: .top) { pageContent }.clipped()
                } else { ScrollView { pageContent } }
            }
        }
        .background { NightBackdrop(poster: store.selected.map { store.asset($0.poster) }) }
        .font(.system(size: 13)).foregroundStyle(paper).toggleStyle(NightToggleStyle()).tint(lantern)
        .alert("Lo-fi Night", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
            Button("OK") { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
        .confirmationDialog("Remove \(removing?.title ?? "video") from this library?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button("Remove from library", role: .destructive) { if let scene = removing { store.remove(scene) }; removing = nil }
            Button("Cancel", role: .cancel) { removing = nil }
        } message: { Text("Your original video is kept. Only the copy managed by Lo-fi Night is removed.") }
        .alert("Rename scene", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Scene name", text: $newTitle)
            Button("Save") { if let scene = renaming { store.rename(scene, title: newTitle) }; renaming = nil }
            Button("Cancel", role: .cancel) { renaming = nil }
        }
        .sheet(item: $controller.previewScene) { scene in
            PreviewView(scene: scene, url: store.asset(scene.movie))
        }
    }
    private var pageContent: some View {
        VStack(alignment: .leading, spacing: 24) {
            if page == "Library" { library }
            else if page == "Preferences" { preferences }
            else { about }
        }.padding(32).padding(.top, 14).frame(maxWidth: .infinity, alignment: .leading)
    }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 30) {
            HStack(spacing: 12) {
                Text("夜").font(kanji(20)).foregroundStyle(paper)
                    .frame(width: 36, height: 36)
                    .background(vermilion, in: RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(paper.opacity(0.35), lineWidth: 1).padding(3))
                    .shadow(color: vermilion.opacity(0.55), radius: 10)
                VStack(alignment: .leading, spacing: 3) {
                    Text("lo-fi night").font(mincho(18, .semibold))
                    Text("東京 · after hours").font(kanji(10)).foregroundStyle(muted)
                }
            }.padding(.bottom, 6)
            VStack(spacing: 4) {
                nav("Library", jp: "ライブラリ", icon: "square.grid.2x2")
                nav("Preferences", jp: "設定", icon: "slider.horizontal.3")
                nav("About", jp: "について", icon: "moon.haze")
            }
            Spacer()
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 7) {
                    Circle().fill(store.document.wallpaperEnabled ? neon : muted.opacity(0.6)).frame(width: 6, height: 6)
                        .shadow(color: store.document.wallpaperEnabled ? neon : .clear, radius: 4)
                    Text(store.document.wallpaperEnabled ? "ON AIR" : "DESKTOP OFF")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced)).tracking(1.8)
                        .foregroundStyle(store.document.wallpaperEnabled ? neon : muted)
                }
                Text(store.selected?.title ?? "Choose your first scene").font(mincho(13, .medium)).lineLimit(2)
                Text("Made for slow evenings.").font(.system(size: 10)).foregroundStyle(muted)
            }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(hairline))
        }.padding(20).padding(.top, 24).frame(width: 200).background(.black.opacity(0.32))
    }
    private func nav(_ title: String, jp: String, icon: String) -> some View {
        let active = page == title
        return Button { page = title } label: {
            HStack(spacing: 11) {
                Image(systemName: icon).frame(width: 16)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).fontWeight(active ? .semibold : .regular)
                    Text(jp).font(kanji(9)).opacity(0.7)
                }
                Spacer()
                if title == "Library" { Text("\(store.document.scenes.count)").font(.system(size: 10, design: .monospaced)).foregroundStyle(muted) }
            }.padding(.horizontal, 12).padding(.vertical, 8)
                .foregroundStyle(active ? lantern : muted)
                .background(active ? lantern.opacity(0.09) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                .overlay(alignment: .leading) {
                    if active { Capsule().fill(lantern).frame(width: 3, height: 20).shadow(color: lantern, radius: 5).offset(x: -1) }
                }
        }.buttonStyle(.plain)
    }
    @ViewBuilder private var library: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                eyebrow("今夜", "YOUR NIGHT, ON LOOP")
                Text("City lights. Quiet nights.").font(mincho(32, .medium))
                Text("A little atmosphere, every time you open your Mac.").foregroundStyle(muted)
            }
            Spacer()
            Button { controller.importVideos() } label: { Label(store.importing ? "Importing…" : "Add videos", systemImage: "plus") }
                .buttonStyle(LanternButtonStyle()).disabled(store.importing || !store.canWrite)
        }
        if !store.canWrite {
            Text("Your saved library needs attention. Its files have been preserved. Open the library folder from Preferences to recover it.")
                .padding().background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        } else if !store.document.onboardingCompleted {
            HStack(spacing: 16) {
                Image(systemName: "lamp.ceiling.fill").font(.title2).foregroundStyle(lantern).shadow(color: lantern.opacity(0.7), radius: 8)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome to your night shift.").font(mincho(15, .semibold))
                    Text("Try an original scene below, or bring your own videos. Nothing changes until you press Apply.")
                        .font(.system(size: 12)).foregroundStyle(muted)
                }
                Spacer()
                Button("Got it") { store.completeOnboarding() }.buttonStyle(GlassButtonStyle())
            }.padding(16).glassCard()
        }
        if let selected = store.selected {
            ZStack(alignment: .bottomLeading) {
                Poster(url: store.asset(selected.poster)).frame(height: 260).clipped()
                LinearGradient(colors: [.clear, ink.opacity(0.35), ink.opacity(0.92)], startPoint: .top, endPoint: .bottom)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(store.document.wallpaperEnabled ? "● ON YOUR DESKTOP" : "READY WHEN YOU ARE")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced)).tracking(2.2).foregroundStyle(neon)
                            .shadow(color: neon.opacity(0.8), radius: 6)
                        Text(selected.title).font(mincho(28, .medium)).shadow(color: .black.opacity(0.6), radius: 8)
                        Text("\(Int(selected.duration))s loop  ·  Silent  ·  \(store.document.wallpaperEnabled ? "Rotation enabled in Preferences" : "Original starter collection")")
                            .font(.system(size: 11)).foregroundStyle(.white.opacity(0.65))
                    }
                    Spacer()
                    Button { controller.preview(selected) } label: { Image(systemName: "play.fill").padding(8) }
                        .buttonStyle(GlassButtonStyle()).help("Preview video")
                    Button("Apply to desktop") { store.select(selected) }.buttonStyle(LanternButtonStyle()).disabled(!store.canWrite)
                }.padding(24)
            }.frame(height: 260).clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(hairline))
                .shadow(color: lantern.opacity(0.14), radius: 30, y: 10)
        }
        HStack {
            eyebrow("夜景", "THE COLLECTION")
            Spacer()
            Image(systemName: "magnifyingglass").foregroundStyle(muted)
            if CommandLine.arguments.contains("--render-preview") {
                Text("Find a scene").foregroundStyle(muted).frame(width: 135, alignment: .leading)
            } else { TextField("Find a scene", text: $search).textFieldStyle(.plain).frame(width: 135) }
        }
        let scenes = store.document.scenes.filter { search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) }
        if scenes.isEmpty {
            ContentUnavailableView(search.isEmpty ? "Start your collection" : "No matching scenes", systemImage: "moon.stars",
                description: Text(search.isEmpty ? "Add an MP4 or MOV to make it part of your night." : "Try another name."))
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 16)], spacing: 18) {
                ForEach(scenes) { scene in sceneCard(scene) }
            }
        }
        HStack(spacing: 6) {
            Image(systemName: "cloud.rain")
            Text("Playback rests when your desktop is hidden. Your library stays on your Mac.")
        }.font(.system(size: 11)).foregroundStyle(muted).padding(.top, 2)
    }
    private func sceneCard(_ scene: LofiCore.Scene) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { controller.preview(scene) } label: {
                ZStack(alignment: .topTrailing) {
                    Poster(url: store.asset(scene.poster)).aspectRatio(16 / 9, contentMode: .fit).clipped()
                    if scene.id == store.selected?.id {
                        Text("今夜").font(kanji(10)).foregroundStyle(paper).padding(.horizontal, 7).padding(.vertical, 4)
                            .background(vermilion, in: RoundedRectangle(cornerRadius: 4)).padding(9).shadow(radius: 4)
                    }
                }.clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(scene.id == store.selected?.id ? lantern.opacity(0.85) : hairline, lineWidth: scene.id == store.selected?.id ? 1.5 : 1))
                    .shadow(color: scene.id == store.selected?.id ? lantern.opacity(0.35) : .black.opacity(0.35), radius: scene.id == store.selected?.id ? 14 : 8, y: 4)
            }.buttonStyle(.plain).disabled(!store.canWrite)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(scene.title).font(mincho(13, .medium)).lineLimit(1)
                    Text("\(Int(scene.duration))s  ·  \(scene.attribution == nil ? "Your video" : "Starter scene")")
                        .font(.system(size: 10)).foregroundStyle(muted)
                }
                Spacer(minLength: 0)
                if CommandLine.arguments.contains("--render-preview") {
                    Image(systemName: "ellipsis").foregroundStyle(muted)
                } else { Menu {
                    Button("Apply to desktop") { store.select(scene) }
                    Button("Preview") { controller.preview(scene) }
                    Button("Rename…") { renaming = scene; newTitle = scene.title }
                    Button("Move earlier") { store.move(scene, offset: -1) }
                    Button("Move later") { store.move(scene, offset: 1) }
                    Divider()
                    if let attribution = scene.attribution {
                        Text("\(attribution.author) · \(attribution.license)")
                    }
                    Button("Remove…", role: .destructive) { removing = scene }
                } label: { Image(systemName: "ellipsis").frame(width: 14) }.menuStyle(.borderlessButton).fixedSize().disabled(!store.canWrite) }
            }
        }
    }
    @ViewBuilder private var preferences: some View {
        eyebrow("設定", "SET THE RHYTHM")
        Text("A desktop that knows when to rest.").font(mincho(30, .medium))
        preferenceGroup("Rotation") {
            settingToggle("A new scene every day", key: \.rotateDaily)
            settingToggle("A new scene when the lid reopens", key: \.rotateOnLidOpen)
            Text("Scenes follow your library order. Repeated wake notifications count as one reopening.").font(.caption).foregroundStyle(muted)
        }
        preferenceGroup("Playback & energy") {
            settingToggle("Pause animations", key: \.animationsPaused)
            settingToggle("Pause in Low Power Mode", key: \.pauseInLowPower)
            Text("Video plays on the MacBook screen. External displays use a matching still. Playback pauses while the desktop is hidden or the lid is closed.").font(.caption).foregroundStyle(muted)
            Divider()
            HStack { Text("Pause while these apps are active"); Spacer(); Button("Add app…") { controller.addPauseApplication() } }
            ForEach(store.document.settings.pauseApplicationIDs, id: \.self) { id in
                HStack {
                    Text(NSWorkspace.shared.urlForApplication(withBundleIdentifier: id)?.deletingPathExtension().lastPathComponent ?? id).foregroundStyle(muted)
                    Spacer()
                    Button { store.updateSettings { $0.pauseApplicationIDs.removeAll { $0 == id } } } label: { Image(systemName: "minus.circle") }.buttonStyle(.plain).accessibilityLabel("Remove \(id)")
                }
            }
        }
        preferenceGroup("Your Mac") {
            Toggle("Open Lo-fi Night at login", isOn: Binding(get: { controller.loginEnabled }, set: controller.setLogin))
            HStack {
                Text("Files stay in your local library").foregroundStyle(muted); Spacer()
                Button("Open folder") { NSWorkspace.shared.open(store.root) }
            }
            HStack {
                Text(controller.playbackStatus).font(.caption).foregroundStyle(muted); Spacer()
                Button("Restore previous wallpaper") { store.setEnabled(false) }.disabled(!store.canWrite)
            }
        }.disabled(!store.canWrite)
    }
    private func settingToggle(_ title: String, key: WritableKeyPath<LofiCore.Settings, Bool>) -> some View {
        Toggle(title, isOn: Binding(get: { store.document.settings[keyPath: key] }, set: { value in store.updateSettings { $0[keyPath: key] = value } })).disabled(!store.canWrite)
    }
    private func preferenceGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(mincho(16, .semibold)); content().buttonStyle(GlassButtonStyle())
        }.padding(22).frame(maxWidth: .infinity, alignment: .leading).glassCard()
    }
    private var about: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("夜").font(kanji(40)).foregroundStyle(paper).frame(width: 72, height: 72)
                .background(vermilion, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(paper.opacity(0.35)).padding(5))
                .shadow(color: vermilion.opacity(0.5), radius: 18)
            Text("Lo-fi Night").font(mincho(40, .medium))
            Text("A quieter desktop. A little neon. A new night, every time.").font(.title3).foregroundStyle(muted)
            Text("Version 0.3.1 · Apple silicon · macOS 14+").foregroundStyle(muted)
            Divider()
            Text("Original starter scenes").font(.headline)
            Text("Original painted Tokyo-night scenes created for Lo-fi Night and released under CC0 1.0. They depict imagined Japanese city nights, not specific real locations. Rain, steam, lights and reflections move within a fixed scene.").foregroundStyle(muted)
            Text("Imported videos belong to their respective creators. Lo-fi Night never uploads or shares your collection.").foregroundStyle(muted)
            Text("Quit from the menu bar to stop playback and restore your previous wallpaper. Disable Open at login before removing the app.").font(.caption).foregroundStyle(muted)
        }.frame(maxWidth: 680, alignment: .leading)
    }
    private func eyebrow(_ jp: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Text(jp).font(kanji(11)).foregroundStyle(neon).shadow(color: neon.opacity(0.7), radius: 5)
            Rectangle().fill(neon.opacity(0.5)).frame(width: 14, height: 1)
            Text(text).font(.system(size: 9, weight: .semibold, design: .monospaced)).tracking(2.2).foregroundStyle(lantern.opacity(0.85))
        }
    }
}

private struct Poster: View {
    let url: URL
    var body: some View {
        if let image = NSImage(contentsOf: url) { Image(nsImage: image).resizable().scaledToFill() }
        else { Rectangle().fill(panel).overlay(Image(systemName: "film").foregroundStyle(muted)) }
    }
}

private struct PreviewView: View {
    let scene: LofiCore.Scene
    @State private var player: AVPlayer
    @Environment(\.dismiss) private var dismiss
    init(scene: LofiCore.Scene, url: URL) { self.scene = scene; _player = State(initialValue: AVPlayer(url: url)) }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text(scene.title).font(.headline); Spacer(); Button("Done") { dismiss() } }
            VideoPlayer(player: player).frame(width: 800, height: 450)
            if let attribution = scene.attribution { Text("\(attribution.author) · \(attribution.license)").font(.caption).foregroundStyle(.secondary) }
        }.padding(20).onAppear { player.isMuted = true; player.play() }.onDisappear { player.pause(); player.replaceCurrentItem(with: nil) }
    }
}

private struct NightToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer()
                ZStack {
                    Capsule().fill(configuration.isOn ? lantern : Color.white.opacity(0.14))
                        .shadow(color: configuration.isOn ? lantern.opacity(0.6) : .clear, radius: 6)
                    Circle().fill(configuration.isOn ? ink : Color.white.opacity(0.8))
                        .frame(width: 12, height: 12).offset(x: configuration.isOn ? 7 : -7)
                }.frame(width: 32, height: 18)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

private struct NightBackdrop: View {
    let poster: URL?
    var body: some View {
        ZStack {
            ink
            if let poster { Poster(url: poster).blur(radius: 80).scaleEffect(1.3).opacity(0.55) }
            LinearGradient(colors: [ink.opacity(0.55), ink.opacity(0.88), ink.opacity(0.96)], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [lantern.opacity(0.10), .clear], center: .topTrailing, startRadius: 0, endRadius: 700)
            RadialGradient(colors: [neon.opacity(0.07), .clear], center: .bottomLeading, startRadius: 0, endRadius: 650)
            if let grain = Grain.image {
                Image(decorative: grain, scale: 1).resizable(resizingMode: .tile).opacity(0.05).blendMode(.overlay)
            }
        }.ignoresSafeArea()
    }
}

private enum Grain {
    static let image: CGImage? = {
        guard let noise = CIFilter(name: "CIRandomGenerator")?.outputImage?
            .cropped(to: CGRect(x: 0, y: 0, width: 256, height: 256))
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0]) else { return nil }
        return CIContext().createCGImage(noise, from: noise.extent)
    }()
}

private struct LanternButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 12, weight: .semibold)).foregroundStyle(ink)
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(LinearGradient(colors: [Color(red: 1, green: 0.78, blue: 0.52), lantern], startPoint: .top, endPoint: .bottom), in: Capsule())
            .shadow(color: lantern.opacity(configuration.isPressed ? 0.2 : 0.45), radius: 10, y: 2)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

private struct GlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 12, weight: .medium)).foregroundStyle(paper)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(.white.opacity(configuration.isPressed ? 0.14 : 0.08), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.14)))
    }
}

private extension View {
    func glassCard() -> some View {
        background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(hairline))
    }
}
