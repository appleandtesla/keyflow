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
    @State private var keyboardVelocity = 127.0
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
                    GroupBox {
                        if selectedVideo != nil {
                            VideoPlayer(player: player)
                                .overlay {
                                    if !isPlaying {
                                        ZStack {
                                            Color.black.opacity(0.28)
                                            Button { togglePlay() } label: {
                                                Image(systemName: "play.fill")
                                                    .font(.title2)
                                                    .foregroundStyle(.white)
                                                    .frame(width: 64, height: 64)
                                                    .background(.regularMaterial, in: Circle())
                                            }
                                        }
                                    }
                                }
                                .frame(minHeight: 400, maxHeight: 400)
                        }
                        else { ContentUnavailableView("选择一首练习曲开始", systemImage: "play.rectangle", description: Text("内置素材已准备好，也可以批量导入文件夹")).frame(maxWidth: .infinity, minHeight: 400, maxHeight: 400) }
                        HStack(spacing: 14) {
                            Button { showingFileImporter = true } label: { Image(systemName: "plus") }.buttonStyle(.borderedProminent).help("导入视频")
                            Button { showingFolderImporter = true } label: { Image(systemName: "folder.badge.plus") }.buttonStyle(.bordered).help("批量导入文件夹")
                            Spacer()
                            Button("从头播放", systemImage: "backward.end.fill") { restartVideo() }
                            Button(isPlaying ? "暂停" : "播放", systemImage: isPlaying ? "pause.fill" : "play.fill") { togglePlay() }
                            Button(isLooping ? "单曲循环中" : "单曲循环", systemImage: "repeat") { isLooping.toggle() }.fixedSize()
                            Spacer()
                            Menu("速度 \(speed, specifier: "%.2g")×") { Button("0.5×") { speed = 0.5 }; Button("0.75×") { speed = 0.75 }; Button("1×") { speed = 1.0 }; Button("1.25×") { speed = 1.25 } }
                            HStack(spacing: 6) {
                                Image(systemName: "speaker.wave.2.fill")
                                Slider(value: $videoVolume, in: 0...1, step: 0.05).frame(width: 130)
                                Text("\(Int(videoVolume * 100))%")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .frame(width: 44, alignment: .trailing)
                            }
                        }.padding(.top, 8)
                    }.frame(width: max(0, geometry.size.width * 0.66)).layoutPriority(1)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                    GroupBox("练习曲目") {
                        VStack(alignment: .leading, spacing: 8) {
                            VideoLibraryList(urls: library, selected: selectedVideo, onSelect: open).frame(height: 320)
                            Spacer(minLength: 0)
                            Divider().padding(.vertical, 4)
                            HStack {
                                Text("灵敏度").font(.footnote).frame(width: 60, alignment: .leading)
                                Slider(value: $keyboardVelocity, in: 35...127, step: 1)
                                Text("\(Int((keyboardVelocity - 35) / 92 * 100))%").font(.caption).monospacedDigit().frame(width: 44, alignment: .trailing)
                            }
                            HStack {
                                Text("键盘音量").font(.footnote).frame(width: 60, alignment: .leading)
                                Slider(value: $keyboardVolume, in: 0...1)
                                Text("\(Int(keyboardVolume * 100))%").font(.caption).monospacedDigit().frame(width: 44, alignment: .trailing)
                            }
                        }
                    }.frame(width: max(0, geometry.size.width * 0.34 - 16), height: 450)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                    }
                    }.frame(height: 490)
                    GroupBox {
                        PianoKeyboardView(viewModel: keyboard.viewModel, style: ClassicStyle())
                        .frame(height: 230)
                    }
                    .frame(maxWidth: .infinity, alignment: .top)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18))
                }.padding(.horizontal, 12).padding(.top, 8)
            }.scrollDisabled(true)
        }
        .persistentSystemOverlays(.hidden)
        .statusBarHidden(true)
        .onAppear { loadBundledVideos(); keyboard.velocity = UInt8(keyboardVelocity); PianoSound.shared.volume = Float(keyboardVolume); player.volume = Float(videoVolume) }
        .onChange(of: keyboardVelocity) { _, value in keyboard.velocity = UInt8(value) }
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
        library = bundled.filter { $0.pathComponents.contains("初始音乐素材") || $0.lastPathComponent.contains("YAMAHA MUSIC SCHOOL") }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        if let first = library.first { open(first) }
    }
    private func add(_ urls: [URL]) { let videos = urls.filter { ["mp4","mov","m4v"].contains($0.pathExtension.lowercased()) }; let destination = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]; for url in videos { let target = destination.appendingPathComponent(url.lastPathComponent); if url.startAccessingSecurityScopedResource() { try? FileManager.default.removeItem(at: target); try? FileManager.default.copyItem(at: url, to: target); url.stopAccessingSecurityScopedResource(); library.append(target) } }; if let first = library.last { open(first) } }
    private func importFolder(_ url: URL) { guard url.startAccessingSecurityScopedResource() else { return }; defer { url.stopAccessingSecurityScopedResource() }; let urls = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil).filter { ["mp4","mov","m4v"].contains($0.pathExtension.lowercased()) }) ?? []; add(urls) }
    private func open(_ url: URL) { player.pause(); isPlaying = false; selectedVideo = url; player = AVPlayer(url: url); player.actionAtItemEnd = isLooping ? .none : .pause }
    private func restartVideo() { player.seek(to: .zero); player.playImmediately(atRate: Float(speed)); isPlaying = true }
    private func togglePlay() { if isPlaying { player.pause(); isPlaying = false } else { player.playImmediately(atRate: Float(speed)); isPlaying = true } }
}

struct VideoLibraryList: View {
    let urls: [URL]
    let selected: URL?
    let onSelect: (URL) -> Void
    var body: some View {
        ScrollView { VStack(spacing: 0) { ForEach(urls, id: \.self) { url in
            Button { onSelect(url) } label: {
                HStack {
                    Image(systemName: selected == url ? "play.circle.fill" : "play.circle")
                        .foregroundStyle(selected == url ? .green : .secondary)
                    Text(url.deletingPathExtension().lastPathComponent).lineLimit(2)
                    Spacer()
                    if selected == url { Image(systemName: "waveform").foregroundStyle(.tint) }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .background(selected == url ? Color.accentColor.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 10))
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
    var volume: Float { get { sampler.volume } set { sampler.volume = newValue } }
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
