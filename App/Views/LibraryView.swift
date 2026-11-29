import SwiftUI
import AVKit
import LofiCore

private let ink = Color(red: 0.035, green: 0.045, blue: 0.085)
private let panel = Color(red: 0.065, green: 0.075, blue: 0.125)
private let mint = Color(red: 0.47, green: 0.91, blue: 0.85)
private let muted = Color(red: 0.57, green: 0.60, blue: 0.70)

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
            Divider().overlay(.white.opacity(0.06))
            Group {
                if CommandLine.arguments.contains("--render-preview") {
                    pageContent.frame(maxHeight: .infinity, alignment: .top).clipped()
                } else { ScrollView { pageContent } }
            }.background(ink)
        }
        .font(.system(size: 13)).foregroundStyle(.white).toggleStyle(NightToggleStyle())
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
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 10) {
                Image(systemName: "moon.stars.fill").font(.system(size: 22)).foregroundStyle(mint)
                VStack(alignment: .leading, spacing: 2) {
                    Text("lo-fi night").font(.system(size: 18, weight: .semibold, design: .rounded))
                    Text("A quieter desktop").font(.system(size: 10)).foregroundStyle(muted)
                }
            }.padding(.bottom, 10)
            VStack(spacing: 6) {
                nav("Library", icon: "square.grid.2x2")
                nav("Preferences", icon: "slider.horizontal.3")
                nav("About", icon: "sparkles")
            }
            Spacer()
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Circle().fill(store.document.wallpaperEnabled ? mint : muted).frame(width: 5, height: 5)
                    Text(store.document.wallpaperEnabled ? "DESKTOP ON" : "DESKTOP OFF")
                        .font(.system(size: 9, weight: .semibold, design: .monospaced)).tracking(1.5)
                }
                Text(store.selected?.title ?? "Choose your first scene").font(.system(size: 12, weight: .medium)).lineLimit(2)
                Text("Made for slow evenings.").font(.system(size: 10)).foregroundStyle(muted)
            }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 12))
        }.padding(20).padding(.top, 24).frame(width: 192).background(panel.opacity(0.6))
    }
    private func nav(_ title: String, icon: String) -> some View {
        Button { page = title } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 16)
                Text(title).fontWeight(page == title ? .semibold : .regular)
                Spacer()
                if title == "Library" { Text("\(store.document.scenes.count)").font(.system(size: 10, design: .monospaced)).foregroundStyle(muted) }
            }.padding(.horizontal, 12).padding(.vertical, 11)
                .foregroundStyle(page == title ? mint : muted)
                .background(page == title ? mint.opacity(0.08) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(.plain)
    }
    @ViewBuilder private var library: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 8) {
                eyebrow("YOUR NIGHT, ON LOOP")
                Text("City lights. Quiet nights.").font(.system(size: 28, weight: .semibold, design: .rounded))
                Text("A little atmosphere, every time you open your Mac.").foregroundStyle(muted)
            }
            Spacer()
            Button { controller.importVideos() } label: { Label(store.importing ? "Importing…" : "Add videos", systemImage: "plus") }
                .buttonStyle(.borderedProminent).tint(mint).foregroundStyle(ink).disabled(store.importing || !store.canWrite)
        }
        if !store.canWrite {
            Text("Your saved library needs attention. Its files have been preserved. Open the library folder from Preferences to recover it.")
                .padding().background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        } else if !store.document.onboardingCompleted {
            HStack(spacing: 16) {
                Image(systemName: "hand.wave").font(.title2).foregroundStyle(mint)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome to your night shift.").fontWeight(.semibold)
                    Text("Try an original scene below, or bring your own videos. Nothing changes until you press Apply.")
                        .font(.system(size: 12)).foregroundStyle(muted)
                }
                Spacer()
                Button("Got it") { store.completeOnboarding() }.buttonStyle(.bordered)
            }.padding(16).background(mint.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
        }
        if let selected = store.selected {
            ZStack(alignment: .bottomLeading) {
                Poster(url: store.asset(selected.poster)).frame(height: 235).clipped()
                LinearGradient(colors: [.clear, .black.opacity(0.88)], startPoint: .top, endPoint: .bottom)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(store.document.wallpaperEnabled ? "ON YOUR DESKTOP" : "READY WHEN YOU ARE")
                            .font(.system(size: 9, weight: .medium, design: .monospaced)).tracking(2).foregroundStyle(mint)
                        Text(selected.title).font(.system(size: 25, weight: .medium, design: .rounded))
                        Text("\(Int(selected.duration))s loop  ·  Silent  ·  \(store.document.wallpaperEnabled ? "Rotation enabled in Preferences" : "Original starter collection")")
                            .font(.system(size: 11)).foregroundStyle(.white.opacity(0.65))
                    }
                    Spacer()
                    Button { controller.preview(selected) } label: { Image(systemName: "play.fill").padding(8) }
                        .buttonStyle(.bordered).help("Preview video")
                    Button("Apply to desktop") { store.select(selected) }.buttonStyle(.borderedProminent).tint(mint).foregroundStyle(ink).disabled(!store.canWrite)
                }.padding(23)
            }.frame(height: 235).clipShape(RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.08)))
        }
        HStack {
            eyebrow("THE COLLECTION")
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
            Image(systemName: "leaf")
            Text("Playback rests when your desktop is hidden. Your library stays on your Mac.")
        }.font(.system(size: 11)).foregroundStyle(muted).padding(.top, 2)
    }
    private func sceneCard(_ scene: LofiCore.Scene) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { controller.preview(scene) } label: {
                ZStack(alignment: .topTrailing) {
                    Poster(url: store.asset(scene.poster)).aspectRatio(16 / 9, contentMode: .fit).clipped()
                    if scene.id == store.selected?.id {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(mint).padding(9).shadow(radius: 5)
                    }
                }.clipShape(RoundedRectangle(cornerRadius: 10))
            }.buttonStyle(.plain).disabled(!store.canWrite)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(scene.title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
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
        eyebrow("SET THE RHYTHM")
        Text("A desktop that knows when to rest.").font(.system(size: 27, weight: .semibold, design: .rounded))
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
            Text(title).font(.system(size: 15, weight: .semibold)); content()
        }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(panel, in: RoundedRectangle(cornerRadius: 12))
    }
    private var about: some View {
        VStack(alignment: .leading, spacing: 22) {
            Image(systemName: "moon.stars.fill").font(.system(size: 45)).foregroundStyle(mint)
            Text("Lo-fi Night").font(.system(size: 36, weight: .semibold, design: .rounded))
            Text("A quieter desktop. A little neon. A new night, every time.").font(.title3).foregroundStyle(muted)
            Text("Version 0.3.1 · Apple silicon · macOS 14+").foregroundStyle(muted)
            Divider()
            Text("Original starter scenes").font(.headline)
            Text("Original painted Tokyo-night scenes created for Lo-fi Night and released under CC0 1.0. They depict imagined Japanese city nights, not specific real locations. Rain, steam, lights and reflections move within a fixed scene.").foregroundStyle(muted)
            Text("Imported videos belong to their respective creators. Lo-fi Night never uploads or shares your collection.").foregroundStyle(muted)
            Text("Quit from the menu bar to stop playback and restore your previous wallpaper. Disable Open at login before removing the app.").font(.caption).foregroundStyle(muted)
        }.frame(maxWidth: 680, alignment: .leading)
    }
    private func eyebrow(_ text: String) -> some View {
        Text(text).font(.system(size: 9, weight: .semibold, design: .monospaced)).tracking(2).foregroundStyle(mint.opacity(0.8))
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
                    Capsule().fill(configuration.isOn ? mint : Color.white.opacity(0.16))
                    Circle().fill(configuration.isOn ? ink : Color.white.opacity(0.8))
                        .frame(width: 12, height: 12).offset(x: configuration.isOn ? 7 : -7)
                }.frame(width: 32, height: 18)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}
