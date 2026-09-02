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
    @State private var player = AVPlayer()
    @State private var practiceCounts: [String: Int] = UserDefaults.standard.dictionary(forKey: "KeyFlow.practiceCounts") as? [String: Int] ?? [:]
    @State private var countdownEnd: Date?
    @State private var countdownRemaining: TimeInterval?
    @State private var countdownPaused = false
    @State private var showingCountdownOptions = false
    @State private var countdownMessage = false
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
                            Image("KeyFlowIcon")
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
                    VStack(alignment: .leading, spacing: 0) {
                        Text("LIST")
                            .font(.headline)
                            .tracking(1.2)
                            .frame(height: 30, alignment: .center)
                        Divider()
                            .padding(.bottom, 8)
                        VStack(alignment: .leading, spacing: 0) {
                            VideoLibraryList(urls: library, selected: selectedVideo, isPlaying: isPlaying, practiceCounts: practiceCounts, onSelect: { url in
                                if selectedVideo == url {
                                    togglePlay()
                                } else {
                                    open(url)
                                }
                            })
                                .padding(.top, 0)
                                .frame(maxHeight: .infinity)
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
        .overlay(alignment: .topTrailing) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack(spacing: 6) {
                    HStack(spacing: 0) {
                        Text(clockPart(context.date, .hour))
                        Text(":").opacity(clockSecond(context.date) % 2 == 0 ? 1 : 0.25)
                        Text(clockPart(context.date, .minute))
                        Text(":").opacity(clockSecond(context.date) % 2 == 0 ? 1 : 0.25)
                        Text(clockPart(context.date, .second))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .monospacedDigit()
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .frame(width: 68, alignment: .center)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.92), in: Capsule())
                    .foregroundStyle(.white)
                    .shadow(color: .orange.opacity(0.25), radius: 6, y: 2)
                    if countdownEnd != nil || countdownPaused {
                        Button {
                            toggleCountdownPause(at: context.date)
                        } label: {
                            Text(countdownText(at: context.date))
                                .monospacedDigit()
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: true)
                                .foregroundStyle(countdownColor(at: context.date))
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .frame(width: 68, height: 30)
                        }
                        .buttonStyle(.plain)
                        .contentShape(Capsule())
                        .background(Color.orange.opacity(0.92), in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.75), lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.14), radius: 8, y: 4)
                    }
                    Button {
                        showingCountdownOptions = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "timer")
                            Text("计时")
                        }
                            .font(.system(size: 14, weight: .semibold))
                            .fixedSize(horizontal: true, vertical: true)
                            .frame(width: 68, height: 30)
                    }
                    .buttonStyle(.plain)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.7), lineWidth: 1))
                    .contentShape(Capsule())
                    .zIndex(10)
                    .confirmationDialog("设置倒计时", isPresented: $showingCountdownOptions, titleVisibility: .visible) {
                        ForEach([1, 5, 10, 15, 30, 60], id: \.self) { minutes in
                            Button("\(minutes)分") { startCountdown(minutes: minutes) }
                        }
                        if countdownEnd != nil || countdownPaused {
                            Button(countdownPaused ? "继续" : "暂停") { toggleCountdownPause(at: context.date) }
                            Button("取消倒计时", role: .destructive) {
                                countdownEnd = nil
                                countdownRemaining = nil
                                countdownPaused = false
                            }
                        }
                        Button("关闭", role: .cancel) {}
                    }
                }
                .fixedSize(horizontal: true, vertical: true)
                .frame(height: 30, alignment: .top)
                .clipped()
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
                .shadow(color: Color.white.opacity(0.9), radius: 3)
                .shadow(color: Color.black.opacity(0.18), radius: 1)
                .safeAreaPadding(.top, 0)
                .padding(.trailing, 16)
                .offset(y: 15)
                .onChange(of: context.date) { _, date in
                    if let end = countdownEnd, date >= end {
                        countdownEnd = nil
                        player.pause()
                        isPlaying = false
                        countdownMessage = true
                    }
                }
            }
        }
        .alert("倒计时结束", isPresented: $countdownMessage) { Button("好的", role: .cancel) {} }
        .onAppear { resetPracticeCountsForCurrentBuild(); loadBundledVideos(); PianoSound.shared.volume = 1.0; player.volume = Float(videoVolume) }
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
        // The built-in library is the app's bundled MP4 collection.  Do not
        // depend on a filename suffix here: the files are intentionally named
        // with the song title only.
        let bundled = Bundle.main.urls(forResourcesWithExtension: "mp4", subdirectory: nil) ?? []
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let imported = (try? FileManager.default.contentsOfDirectory(at: documents, includingPropertiesForKeys: nil))?.filter {
            ["mp4", "mov", "m4v"].contains($0.pathExtension.lowercased())
        } ?? []
        let lessonOrder = [
            "あたらしいひの はじまりだ！", "あつまれ！たんけんたい", "ごきげんぞうさん",
            "しゅっぱつのあさ", "だいすきなパン", "かえるのうた", "ぼくはおうさま！",
            "すてきなくつやさん", "シャムネコきょうだい", "まほうのじゅうたん",
            "つなひきぞうさん", "くじらのくしゃみ", "またあおうね！", "いちごのメヌエット",
            "はとどけい", "ハッピーマーチ！", "きつつきさん", "ジェットコースター",
            "ボールあそび", "ちいさなコックさん", "メリーさんのひつじ", "カルガモのさんぽ",
            "カンガルーはおやこでピョンピョン", "やまへいこう", "ぶんぶんぶん", "まりなげ",
            "コスモス", "いけのあめ", "あかいバラ", "雷鳴と稲妻"
        ]
        library = Array(Set(bundled + imported)).sorted { lhs, rhs in
            let leftName = lhs.deletingPathExtension().lastPathComponent.precomposedStringWithCanonicalMapping
            let rightName = rhs.deletingPathExtension().lastPathComponent.precomposedStringWithCanonicalMapping
            let leftIndex = lessonOrder.firstIndex(of: leftName) ?? lessonOrder.count
            let rightIndex = lessonOrder.firstIndex(of: rightName) ?? lessonOrder.count
            if leftIndex != rightIndex { return leftIndex < rightIndex }
            return leftName.localizedStandardCompare(rightName) == .orderedAscending
        }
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
    private func recordPractice() {
        guard let selectedVideo else { return }
        let key = selectedVideo.lastPathComponent
        practiceCounts[key, default: 0] += 1
        UserDefaults.standard.set(practiceCounts, forKey: "KeyFlow.practiceCounts")
    }
    private func resetPracticeCountsForCurrentBuild() {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        let marker = "\(version)-\(build)"
        let defaults = UserDefaults.standard
        if defaults.string(forKey: "KeyFlow.practiceCountsResetMarker") != marker {
            practiceCounts = [:]
            defaults.removeObject(forKey: "KeyFlow.practiceCounts")
            defaults.set(marker, forKey: "KeyFlow.practiceCountsResetMarker")
        }
    }
    private func startCountdown(minutes: Int) {
        countdownEnd = Date().addingTimeInterval(TimeInterval(minutes * 60))
        countdownRemaining = nil
        countdownPaused = false
    }
    private func countdownText(at date: Date) -> String {
        guard let end = countdownEnd else { return "倒计时" }
        let remaining = max(0, Int(end.timeIntervalSince(date)))
        return String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }
    private func toggleCountdownPause(at date: Date) {
        if countdownPaused {
            countdownEnd = date.addingTimeInterval(countdownRemaining ?? 0)
            countdownRemaining = nil
            countdownPaused = false
        } else if let end = countdownEnd {
            countdownRemaining = max(0, end.timeIntervalSince(date))
            countdownEnd = nil
            countdownPaused = true
        }
    }
    private func countdownColor(at date: Date) -> Color {
        let seconds = countdownPaused ? Int(countdownRemaining ?? 0) : Int((countdownEnd ?? date).timeIntervalSince(date))
        return seconds <= 10 ? .red : (seconds <= 60 ? .orange : .primary)
    }
    private enum ClockPart { case hour, minute, second }
    private func clockPart(_ date: Date, _ part: ClockPart) -> String {
        let components = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        switch part {
        case .hour: return String(format: "%02d", components.hour ?? 0)
        case .minute: return String(format: "%02d", components.minute ?? 0)
        case .second: return String(format: "%02d", components.second ?? 0)
        }
    }
    private func clockSecond(_ date: Date) -> Int {
        Calendar.current.component(.second, from: date)
    }
    private func restartVideo() { player.seek(to: .zero); player.playImmediately(atRate: Float(speed)); isPlaying = true; recordPractice() }
    private func togglePlay() { if isPlaying { player.pause(); isPlaying = false } else { player.playImmediately(atRate: Float(speed)); isPlaying = true; recordPractice() } }
}

struct DropletShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let top = CGPoint(x: rect.midX, y: rect.minY)
        path.move(to: top)
        path.addCurve(to: CGPoint(x: rect.maxX, y: rect.midY * 1.08),
                      control1: CGPoint(x: rect.maxX * 0.88, y: rect.minY + rect.height * 0.18),
                      control2: CGPoint(x: rect.maxX, y: rect.height * 0.43))
        path.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                      control1: CGPoint(x: rect.maxX * 0.94, y: rect.maxY * 0.92),
                      control2: CGPoint(x: rect.midX + rect.width * 0.18, y: rect.maxY))
        path.addCurve(to: CGPoint(x: rect.minX, y: rect.midY * 1.08),
                      control1: CGPoint(x: rect.midX - rect.width * 0.18, y: rect.maxY),
                      control2: CGPoint(x: rect.minX * 1.06, y: rect.maxY * 0.92))
        path.addCurve(to: top,
                      control1: CGPoint(x: rect.minX, y: rect.height * 0.43),
                      control2: CGPoint(x: rect.width * 0.12, y: rect.minY + rect.height * 0.18))
        path.closeSubpath()
        return path
    }
}

struct VideoLibraryList: View {
    let urls: [URL]
    let selected: URL?
    let isPlaying: Bool
    let practiceCounts: [String: Int]
    let onSelect: (URL) -> Void
    var body: some View {
        ScrollView { VStack(spacing: 0) { ForEach(urls, id: \.self) { url in
            Button { onSelect(url) } label: {
                HStack {
                    Image(systemName: selected == url ? "play.circle.fill" : "play.circle")
                        .foregroundStyle(selected == url ? .green : .secondary)
                    Text(url.deletingPathExtension().lastPathComponent).lineLimit(2)
                    Spacer()
                    if let count = practiceCounts[url.lastPathComponent], count > 0 {
                        Text("练习 \(count) 次")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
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
