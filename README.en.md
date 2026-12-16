[English](./README.en.md) | [繁體中文](./README.md)

# [WWSimpleVideoPlayerViewUI](https://swiftpackageindex.com/William-Weng)

[![Swift-5.10+](https://img.shields.io/badge/Swift-5.10+-orange.svg)](https://developer.apple.com/swift/)
[![iOS-17.0+](https://img.shields.io/badge/iOS-17.0+-pink.svg?style=flat)](https://developer.apple.com/swift/)
![TAG](https://img.shields.io/github/v/tag/William-Weng/WWSimpleVideoPlayerViewUI)
![SwiftUI](https://img.shields.io/badge/SwiftUI-supported-green.svg)
![SPM](https://img.shields.io/badge/SPM-supported-brightgreen.svg)
[![LICENSE](https://img.shields.io/badge/LICENSE-MIT-yellow.svg?style=flat)](https://developer.apple.com/swift/)

A lightweight video player view built on top of Apple's `AVPlayerViewController` and `AVPlayer`.

https://github.com/user-attachments/assets/3b740c31-10af-49d7-95eb-faa80c8a94ca

## 🎬 Introduction

- Uses UIKit's `AVPlayerViewController` to display the built-in system playback controls.
- Under the hood, it uses `AVPlayer` to play local or remote media.
- Accepts `Binding<URL>` and `Binding<Bool>` for the video source and autoplay behavior.
- Supports changing the video source during playback, e.g., switching between different `.mp4` or HLS URLs.

## 📦 Installation

### Swift Package Manager

```bash
swift package add https://github.com/William-Weng/WWSimpleVideoPlayerViewUI.git
```

Or in Xcode:

```
File → Add Packages → https://github.com/William-Weng/WWSimpleVideoPlayerViewUI.git
```

## ✨ Features

- Integrates a `UIKit-based` player into `SwiftUI` for fully customized playback controls.
- Supports play, pause, scrubber seeking, and gesture-based volume and brightness adjustment.
- Allows dynamic video source switching via `Binding<WWSimpleVideoPlayerDataSource>`.
- Supports autoplay control via `Binding<Bool>`.
- Works with both local files and remote video sources.

## 🧩 Available Parameters

| Parameter | Description |
|---|---|
| `source` | A `Binding` to the video source URL. |
| `isAutoplay` | A `Binding` indicating whether to enable automatic playback. |
| `videoGravity` | How the video is scaled in the view (`.resizeAspect` / `.resizeAspectFill` / `.resize`). |
| `configure` | Configuration settings for the progress bar’s `style`, `color`, `thumbnail` `capture interval`, and `thumbnail size`. |

## 🚀 Examples

### Basic Playback

```swift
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
    }
}

private extension ContentView {
    
    func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("❌ Failed to set up Audio Session: \(error.localizedDescription)")
        }
    }
}
```

## 📱 Picture-in-Picture (PiP) Requirements & Setup

> To successfully enable Picture-in-Picture (PiP) in your app, you must complete the following project configurations and audio session setups.

1. Xcode Project Capabilities (Background Modes)

You must manually enable background playback permissions for your app. Otherwise, iOS will block the PiP interface from launching.

- Configuration Path: Project Target ➡️ Signing & Capabilities ➡️ Click + Capability in the top-left corner ➡️ Search for and add Background Modes.
- Required Option: In the Background Modes list, ensure you check Audio, AirPlay, and Picture in Picture.

2. Audio Session Setup

- Mandatory Requirement: You must explicitly set the system audio session category to .playback before video playback begins or during app launch.
- Failure Impact: If this is not configured, the native PiP button will automatically hide or appear grayed out and unclickable.
- Best Practice: Call this setup method during app initialization (App.init()) or right when your player manager initializes and prepares to load the video URL. This ensures a seamless transition to PiP when the user swipes to the home screen.

```swift
/// Configures the audio session category to .playback, allowing the app to continue playing audio in the background or in silent mode.
func setupAudioSession() {
    do {
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
        try AVAudioSession.sharedInstance().setActive(true)
    } catch {
        print("❌ Failed to set up Audio Session: \(error.localizedDescription)")
    }
}
```
