//
//  ContentView.swift
//  Example
//
//  Created by William.Weng on 2026/7/7.
//

import SwiftUI
import AVFAudio
import WWSimpleVideoPlayerViewUI

struct ContentView: View {
    
    private let configure: WWSimpleVideoPlayerConfigure = .init(thumb: Image("thumb"), mainColor: .mint, thumbnailStep: 5.0, thumbnailSize: .init(width: 240, height: 136), textColor: .white, progressBarColor: .black.opacity(0.5))
    
    @State var isAutoplay = true
    @State var source: ShortVideo = .init(url: .documentsDirectory.appendingPathComponent("demo.mp4"))

    var body: some View {
        
        WWSimpleVideoPlayerViewUI<ShortVideo>(source: $source, isAutoplay: $isAutoplay, configure: configure)
            .task {
                setupAudioSession()
            }
            .frame(maxWidth: .infinity)
            .background(Color.black)
    }
}

private extension ContentView {
    
    func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("音訊會話設定失敗: \(error.localizedDescription)")
        }
    }
}

#Preview {
    ContentView()
}
