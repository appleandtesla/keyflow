@main
struct KeyFlowApp: App { var body: some Scene { WindowGroup { ContentView() } } }

import SwiftUI
import AVKit

struct ContentView: View {
    @State private var selectedVideo: URL?
    @State private var showingImporter = false
    @State private var isLooping = false
    @State private var speed = 1.0
    @State private var player = AVPlayer()
    private let keys = ["C", "D", "E", "F", "G", "A", "B", "C", "D", "E", "F", "G", "A"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("KeyFlow").font(.title2.bold())
                    Text("把每一次练习，弹成进步。").font(.largeTitle.bold())
                    Text("导入教学视频，放慢速度，循环难点，让每一个音符都弹得更准确。").foregroundStyle(.secondary)
                    GroupBox("视频练习") {
                        if selectedVideo != nil {
                            VideoPlayer(player: player).frame(minHeight: 300).clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            ContentUnavailableView("导入一个练习视频", systemImage: "play.rectangle", description: Text("视频仅在你的 iPad 上播放"))
                                .frame(maxWidth: .infinity, minHeight: 300)
                        }
                        HStack {
                            Button("导入视频", systemImage: "plus") { showingImporter = true }.buttonStyle(.borderedProminent)
                            Button(player.timeControlStatus == .playing ? "暂停" : "播放", systemImage: player.timeControlStatus == .playing ? "pause.fill" : "play.fill") { togglePlay() }
                            Button(isLooping ? "循环中" : "循环", systemImage: "repeat") { isLooping.toggle() }
                            Menu("速度") { ForEach([0.5, 0.75, 1.0, 1.25], id: \.self) { value in Button("\(value, specifier: "%.2g")×") { speed = value; player.rate = Float(value) } } }
                        }.padding(.top, 8)
                    }
                    GroupBox("键盘练习") {
                        HStack(spacing: 2) { ForEach(keys.indices, id: \.self) { index in PianoKey(label: keys[index]) } }.frame(height: 180)
                        Text("点击琴键开始练习 · 也可连接 MIDI 键盘").font(.footnote).foregroundStyle(.secondary).frame(maxWidth: .infinity).padding(.top, 8)
                    }
                }.padding(28)
            }.navigationTitle("钢琴练习室")
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.movie, .mpeg4Movie, .quickTimeMovie]) { result in
            guard case .success(let url) = result else { return }
            selectedVideo = url; player = AVPlayer(url: url); player.actionAtItemEnd = isLooping ? .none : .pause
            if isLooping { NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: player.currentItem, queue: .main) { _ in player.seek(to: .zero); player.play() } }
        }
    }
    private func togglePlay() { if player.timeControlStatus == .playing { player.pause() } else { player.playImmediately(atRate: Float(speed)) } }
}

struct PianoKey: View {
    let label: String
    @State private var pressed = false
    var body: some View { Text(label).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom).padding(.bottom, 12).background(pressed ? Color.green.opacity(0.35) : Color.white).overlay(RoundedRectangle(cornerRadius: 6).stroke(.gray.opacity(0.4))).clipShape(RoundedRectangle(cornerRadius: 6)).onTapGesture { pressed = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { pressed = false } } }
}
