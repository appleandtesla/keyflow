import SwiftUI
import AVKit
import AVFoundation
import AudioKit
import PianoKeyboard
import UniformTypeIdentifiers

@main
struct KeyFlowApp: App { var body: some Scene { WindowGroup { ContentView() } } }

struct ContentView: View {
    @State private var selectedVideo: URL?
    @State private var library: [URL] = []
    @State private var showingFileImporter = false
    @State private var showingFolderImporter = false
    @State private var isLooping = false
    @State private var speed = 1.0
    @State private var videoVolume = 0.8
    @State private var isPlaying = false
    @State private var videoOpacity = 1.0
    @State private var keyboardVolume = 1.0
    @State private var player = AVPlayer()
    @State private var keyboard = KeyboardCoordinator()
    private let notes = ["C", "D", "E", "F", "G", "A", "B", "C", "D", "E", "F", "G", "A"]
    private let blackPositions: [(Int, String)] = [(0,"C♯"),(1,"D♯"),(3,"F♯"),(4,"G♯"),(5,"A♯"),(7,"C♯"),(8,"D♯"),(10,"F♯"),(11,"G♯")]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    GeometryReader { geometry in
                    HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 8) {
                            Image("AppIcon")
                                .resizable()
                                .scaledToFill()
                                .frame(width: 30, height: 30)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            Text("KeyFlow 2.0")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.primary)
                        }
                        .padding(.bottom, 10)
                        if selectedVideo != nil {
                            VideoPlayer(player: player)
                                .frame(minHeight: 440, maxHeight: 440)
                                .allowsHitTesting(false)
                                .opacity(videoOpacity)
                                .animation(.easeInOut(duration: 0.22), value: videoOpacity)
                        }
                        else { ContentUnavailableView("选择一首练习曲开始", systemImage: "play.rectangle", description: Text("内置素材已准备好，也可以批量导入文件夹")).frame(maxWidth: .infinity, minHeight: 440, maxHeight: 440) }
                        Spacer(minLength: 0)
                        HStack(spacing: 18) {
                            Button { showingFileImporter = true } label: { Image(systemName: "plus") }.buttonStyle(.borderedProminent).help("导入视频")
                            Button { showingFolderImporter = true } label: { Image(systemName: "folder.badge.plus") }.buttonStyle(.bordered).help("批量导入文件夹")
                            Spacer()
                            Button { restartVideo() } label: { Image(systemName: "backward.end.fill").font(.title2.bold()).foregroundStyle(.tint).frame(width: 52, height: 44).background(.regularMaterial, in: Circle()) }.help("从头播放")
                            Button { togglePlay() } label: { Image(systemName: isPlaying ? "pause.fill" : "play.fill").font(.title2.bold()).foregroundStyle(.tint).frame(width: 52, height: 44).background(.regularMaterial, in: Circle()) }.help(isPlaying ? "暂停" : "播放")
                            Button { isLooping.toggle() } label: { Image(systemName: "repeat").font(.title2.bold()).foregroundStyle(.tint).frame(width: 52, height: 44).background(.regularMaterial, in: Circle()) }.help("单曲循环")
                                .symbolEffect(.rotate, options: .repeating, isActive: isLooping)
                            Spacer()
                            Menu { Button("0.5×") { speed = 0.5 }; Button("0.75×") { speed = 0.75 }; Button("1×") { speed = 1.0 }; Button("1.25×") { speed = 1.25 } } label: { Image(systemName: "speedometer") }.help("播放速度")
                            HStack(spacing: 6) {
                                Image(systemName: "speaker.wave.2.fill")
                                Slider(value: $videoVolume, in: 0...1, step: 0.05).frame(width: 130)
                                Text("\(Int(videoVolume * 100))%")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .frame(width: 44, alignment: .trailing)
                            }
                        }.padding(.top, 8)
                    }.padding(12).frame(width: max(0, geometry.size.width * 0.66), height: 560, alignment: .top).layoutPriority(1)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("LIST").font(.headline).tracking(1.2)
                        VStack(alignment: .leading, spacing: 8) {
                            VideoLibraryList(urls: library, selected: selectedVideo, isPlaying: isPlaying, onSelect: open).frame(height: 450)
                            Spacer(minLength: 0)
                            Divider().padding(.vertical, 4)
                            HStack {
                                Text("键盘音量").font(.footnote).frame(width: 60, alignment: .leading)
                                Slider(value: $keyboardVolume, in: 0...1, step: 0.05)
                                Text("\(Int(keyboardVolume * 100))%").font(.caption).monospacedDigit().frame(width: 44, alignment: .trailing)
                            }
                        }
                    }.padding(12).frame(width: max(0, geometry.size.width * 0.34 - 16), height: 560)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                    }
                    }.frame(height: 560)
                    VStack(alignment: .leading, spacing: 0) {
                        PianoKeyboardView(viewModel: keyboard.viewModel, style: ClassicStyle())
                        .frame(height: 230)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .top)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                }.padding(.horizontal, 12).padding(.top, 8)
            }.scrollDisabled(true)
        }
        .persistentSystemOverlays(.hidden)
        .statusBarHidden(true)
        .onAppear { loadBundledVideos(); PianoSound.shared.volume = Float(keyboardVolume); player.volume = Float(videoVolume) }
        .onChange(of: keyboardVolume) { _, value in PianoSound.shared.volume = Float(value) }
        .onChange(of: videoVolume) { _, value in player.volume = Float(value) }
        .onChange(of: speed) { _, value in
            if isPlaying { player.rate = Float(value) }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVPlayerItem.didPlayToEndTimeNotification)) { notification in
            guard isLooping, let item = player.currentItem, notification.object as AnyObject? === item else { return }
            player.seek(to: .zero)
            player.playImmediately(atRate: Float(speed))
        }
        .fileImporter(isPresented: $showingFileImporter, allowedContentTypes: [.movie, .mpeg4Movie, .quickTimeMovie], allowsMultipleSelection: true) { result in if case .success(let urls) = result { add(urls) } }
        .fileImporter(isPresented: $showingFolderImporter, allowedContentTypes: [.folder]) { result in if case .success(let url) = result { importFolder(url) } }
    }
    private func loadBundledVideos() {
        let bundled = Bundle.main.urls(forResourcesWithExtension: "mp4", subdirectory: nil) ?? []
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let imported = (try? FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: nil))?.filter {
            ["mp4", "mov", "m4v"].contains($0.pathExtension.lowercased())
        } ?? []
        library = Array(Set(bundled.filter { $0.pathComponents.contains("初始音乐素材") || $0.lastPathComponent.contains("YAMAHA MUSIC SCHOOL") } + imported))
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        if let first = library.first { open(first) }
    }
    private func add(_ urls: [URL]) { let videos = urls.filter { ["mp4","mov","m4v"].contains($0.pathExtension.lowercased()) }; let destination = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]; for url in videos { let target = destination.appendingPathComponent(url.lastPathComponent); if url.startAccessingSecurityScopedResource() { try? FileManager.default.removeItem(at: target); try? FileManager.default.copyItem(at: url, to: target); url.stopAccessingSecurityScopedResource(); library.append(target) } }; if let first = library.last { open(first) } }
    private func importFolder(_ url: URL) { guard url.startAccessingSecurityScopedResource() else { return }; defer { url.stopAccessingSecurityScopedResource() }; let urls = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil).filter { ["mp4","mov","m4v"].contains($0.pathExtension.lowercased()) }) ?? []; add(urls) }
    private func open(_ url: URL) {
        player.pause()
        isPlaying = false
        videoOpacity = 0.35
        selectedVideo = url
        player = AVPlayer(url: url)
        player.actionAtItemEnd = isLooping ? .none : .pause
        withAnimation(.easeInOut(duration: 0.22)) { videoOpacity = 1.0 }
    }
    private func restartVideo() { player.seek(to: .zero); player.playImmediately(atRate: Float(speed)); isPlaying = true }
    private func togglePlay() { if isPlaying { player.pause(); isPlaying = false } else { player.playImmediately(atRate: Float(speed)); isPlaying = true } }
}

struct VideoLibraryList: View {
    let urls: [URL]
    let selected: URL?
    let isPlaying: Bool
    let onSelect: (URL) -> Void
    var body: some View {
        ScrollView { VStack(spacing: 0) { ForEach(urls, id: \.self) { url in
            Button { onSelect(url) } label: {
                HStack {
                    Image(systemName: selected == url ? "play.circle.fill" : "play.circle")
                        .foregroundStyle(selected == url ? .green : .secondary)
                    Text(url.deletingPathExtension().lastPathComponent).lineLimit(2)
                    Spacer()
                    if selected == url {
                        Image(systemName: "waveform")
                            .foregroundStyle(.tint)
                            .symbolEffect(.variableColor.iterative, options: .repeating, isActive: isPlaying)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .background(selected == url ? Color.accentColor.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 10))
                .animation(.easeInOut(duration: 0.18), value: selected)
            }.buttonStyle(.plain)
            Divider()
        } } }
    }
}

final class KeyboardCoordinator: PianoKeyboardDelegate {
    let viewModel = PianoKeyboardViewModel(noteOffset: 48)
    var velocity: UInt8 = 105
    init() { viewModel.numberOfKeys = 25; viewModel.delegate = self }
    func pianoKeyDown(_ keyNumber: Int) { PianoSound.shared.play(UInt8(keyNumber), velocity: velocity) }
    func pianoKeyUp(_ keyNumber: Int) { PianoSound.shared.stop(UInt8(keyNumber)) }
}

final class PianoSound {
    static let shared = PianoSound()
    private let engine = AudioEngine()
    private let sampler = MIDISampler(name: "KeyFlow Piano")
    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        if let bank = Bundle.main.url(forResource: "UprightPianoKW-small-20190703", withExtension: "sf2") { try? sampler.loadMelodicSoundFont(url: bank, preset: 0) }
        engine.output = sampler
        try? engine.start()
    }
    func play(_ note: UInt8, velocity: UInt8 = 105) {
        if engine.avEngine.isRunning == false { try? engine.start() }
        sampler.play(noteNumber: note, velocity: velocity, channel: 0)
    }
    func stop(_ note: UInt8) { sampler.stop(noteNumber: note, channel: 0) }
    var volume: Float {
        get { sampler.volume }
        set {
            // Use a perceptual curve so the percentage matches how loud it feels.
            sampler.volume = min(1, max(0, newValue * newValue))
        }
    }
}

struct PianoKey: View {
    let label: String; let isBlack: Bool; let midiNote: Int; let showLabel: Bool; @State private var pressed = false
    var body: some View {
        Text(showLabel ? label : "").font(.caption2).foregroundStyle(isBlack ? .white : .secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, 10)
            .background(pressed ? Color.green : (isBlack ? Color.black : Color.white))
            .overlay(RoundedRectangle(cornerRadius: isBlack ? 4 : 6).stroke(isBlack ? .black : .gray.opacity(0.45)))
            .clipShape(RoundedRectangle(cornerRadius: isBlack ? 4 : 6))
            .shadow(color: .black.opacity(isBlack ? 0.3 : 0.08), radius: 2, y: 2)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in
                if !pressed { pressed = true; PianoSound.shared.play(UInt8(midiNote)) }
            }.onEnded { _ in
                pressed = false; PianoSound.shared.stop(UInt8(midiNote))
            })
    }
}
