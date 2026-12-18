//
//  ContentView.swift
//  Example
//
//  Created by William.Weng on 2026/7/7.
//

import AVKit
import SwiftUI

// 簡易影片播放器視圖
public struct WWSimpleVideoPlayerViewUI<T: WWSimpleVideoPlayerDataSource>: View {
    
    private let configure: WWSimpleVideoPlayerConfigure
    
    @Binding private var source: T
    @Binding private var isAutoplay: Bool
    
    @State private var manager = VideoPlayerManager()               // 影片播放器管理器（包含 AVPlayer、縮圖生成器等）
    
    @State private var brightness: Double = 0.0                     // 當前螢幕亮度（0.0 ~ 1.0）
    @State private var baseBrightness: Double = 0.0                 // 拖動開始時的基準亮度（用於計算亮度變化量）
    
    @State private var volume: Double = 0.0                         // 當前系統音量（0.0 ~ 1.0）
    @State private var baseVolume: Double = 0.0                     // 拖動開始時的基準音量（用於計算音量變化量）
    
    @State private var showHUD: Bool = false                        // 是否顯示 HUD 視窗
    @State private var hudType: HUDType = .brightness               // 當前 HUD 類型（亮度 / 音量 / 進度）
    @State private var hudResetTask: Task<Void, Never>?             // 用於管理 HUD（例如 play/pause 圖標）的自動隱藏重置任務
        
    @State private var showProgress: Bool = false                   // 是否顯示進度條
    @State private var progressResetTask: Task<Void, Never>?        // 用於管理進度條（progressBar）的自動隱藏重置任務
    
    @State private var currentDirection: DragDirection = .unknown   // 當前拖動方向（水平 / 垂直 / 未知）
    
    @State private var progressText: String = "0:00"                // 目前播放時間的顯示文字 (例如 "1:23")，拖曳時會顯示目標時間
    @State private var horizontalDragStartTime: TimeInterval = 0    // 水平拖曳手勢開始時的播放時間 (秒)，作為計算位移的基準點
    @State private var horizontalDragTargetTime: TimeInterval = 0   // 水平拖曳過程中計算出的目標播放時間 (秒)，手勢結束時才 seek 到這裡
    @State private var isHorizontalDragging = false                 // 是否正在水平拖曳 (快轉/倒轉) 中，用來暫停進度更新並顯示提示 UI
    @State private var videoGravity: AVLayerVideoGravity            // 影片縮放方式 (.resizeAspect / .resizeAspectFill 等)，可由使用者切換，並傳給 AVPlayerView
    
    public var body: some View {
        
        GeometryReader { geometry in
            
            VStack {
                ZStack {
                    AVPlayerView(player: manager.player, showsControls: false, videoGravity: videoGravity)
                        .ignoresSafeArea()
                    controlView(geometry: geometry)
                    hudOverlayView
                        .opacity(hudType == .progress ? 0.0 : 1.0)
                        .allowsHitTesting(false)
                    progressOverlayView
                        .opacity(hudType != .progress ? 0.0 : 1.0)
                        .allowsHitTesting(false)
                    hiddenVolumeView
                }
                .simultaneousGesture(magnifyGesture)
            }.task {
                initPlayer(url: source.url)
                initConfigure()
            }
            .onChange(of: source.url) { _, newUrl in
                initPlayer(url: newUrl)
                initConfigure()
            }
            .onDisappear {
                onDisappearAction()
            }
        }
    }
    
    /// [簡易影片播放器視圖](https://medium.com/彼得潘的-swift-ios-app-開發問題解答集/swiftui-產生-gesture-的三個寫法-48097455832d)
    ///
    /// 主要功能：
    /// - 使用 `VideoPlayer` 播放指定 URL 的影片
    /// - 支援拖動交互：
    ///   - 上下拖動（左區）：調整螢幕亮度
    ///   - 上下拖動（右區）：調整系統音量
    /// - 使用 `hudOverlayView` 顯示 HUD（亮度條、音量條、進度條等）
    /// Description
    /// - Parameters:
    ///   - source: 影片來源的雙向綁定，可讓外部動態更新影片資料
    ///   - isAutoplay: 是否自動播放的雙向綁定
    ///   - configure: 進度條相關設定
    public init(source: Binding<T>, isAutoplay: Binding<Bool>, configure: WWSimpleVideoPlayerConfigure = .default) {
        _source = source
        _isAutoplay = isAutoplay
        self.videoGravity = .resizeAspect
        self.configure = configure
    }
}

// MARK: - 子視圖
private extension WWSimpleVideoPlayerViewUI {
    
    /// HUD 提示視窗（亮度條、音量條、快轉進度等）
    ///
    /// 根據 `hudType` 動態調整視窗大小：
    /// - `.progress`（快轉）：加大視窗以容納 16:9 縮圖
    /// - 其他（亮度 / 音量）：使用較小視窗
    ///
    /// 包含以下内容：
    /// - 亮度 / 音量時：iconView + progressBarView
    ///
    /// 動態調整 HUD 視窗大小：
    /// - 亮度 / 音量：90 x 70（僅顯示 icon + 進度條）
    ///
    /// HUD 的顯示 / 隱藏通過 `showHUD` 控制 `opacity`，並使用動畫
    @ViewBuilder
    var hudOverlayView: some View {
        
        let size: CGSize = .init(width: 90, height: 70)
        
        ZStack {
            
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.black.opacity(0.001))
                .background(
                    BlurView(style: .systemMaterialDark)
                        .frame(width: size.width, height: size.height)
                )
                .opacity(0.7)
            
            VStack(spacing: 12) {
                iconView
                progressBarView
                    .frame(height: 6)
                    .padding(.horizontal, 10)
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 14)
        .frame(width: size.width, height: size.height)
        .cornerRadius(16)
        .shadow(radius: 10)
        .opacity(showHUD ? 1.0 : 0.0)
        .animation(.easeInOut(duration: 0.2), value: showHUD)
    }
    
    /// 影片進度視圖 (及時快進)
    var progressOverlayView: some View {
        
        Text(progressText)
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                BlurView(style: .systemMaterialDark)
                    .opacity(0.7)
            )
            .cornerRadius(16)
            .shadow(radius: 10)
            .opacity(showHUD ? 1.0 : 0.0)
            .animation(.easeInOut(duration: 0.2), value: showHUD)
    }
    
    /// 亮度 / 音量 icon 視圖
    ///
    /// 使用 `hudIcon`（例如 "brightness.up" / "volume"）來顯示對應圖示
    var iconView: some View {
        
        Image(systemName: hudIcon)
            .font(.system(size: 20))
            .foregroundColor(.white)
            .contentTransition(.symbolEffect(.replace))
    }
    
    /// 亮度 / 音量進度條視圖
    ///
    /// 使用 `GeometryReader` 取得父容器寬度，然後根據：
    /// - `brightness`：亮度進度條長度
    /// - `volume`：音量進度條長度
    /// 來計算前景條的寬度
    var progressBarView: some View {
        
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.25))
                Capsule()
                    .fill(configure.mainColor)
                    .frame(width: geometry.size.width * CGFloat(hudType == .brightness ? brightness : volume))
            }
        }
    }
    
    /// 隱藏系統音量HUD用
    var hiddenVolumeView: some View {
        
        HiddenVolumeView()
            .frame(width: 1, height: 1)
            .opacity(0.01)
    }
}

// MARK: - 子視圖
private extension WWSimpleVideoPlayerViewUI {
    
    /// 播放器控制互動區
    /// - 透明背景，但可接收點擊與拖曳手勢
    /// - 點擊：切換播放 / 暫停
    /// - 拖曳：進行影片 seek
    /// - 底部：顯示自訂進度條
    func controlView(geometry: GeometryProxy) -> some View {
        
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .gesture(videoDoubleTapGesture())
                .gesture(videoOneTapGesture())
                .highPriorityGesture(videoDragGesture(screenWidth: geometry.size.width))

            if !manager.isPlaying {
                playPauseHUDView
                    .id("playPauseHUDView")
                    .transition(.opacity.combined(with: .scale))
                    .allowsHitTesting(false)
            }
            
            progressView
                .id("progressBar")
                .opacity(showProgress ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.2), value: showProgress)
        .animation(.easeInOut(duration: 0.2), value: manager.isPlaying)
    }
    
    /// 影片底部的進度條視圖
    var progressView: some View {
        
        VStack {
            Spacer()
                        
            VideoProgressBar(url: source.url, currentTime: manager.currentTime, duration: manager.duration, bufferedTime: manager.bufferedTime, configure: configure)
                .onChanged { seek in
                    progressResetTask?.cancel()
                    progressResetTask = nil
                }
                .onEnded { seek in
                    manager.seek(to: seek)
                    showProgressBarWithAutoHide()
                }
        }
    }
}

// MARK: - 私有屬性
private extension WWSimpleVideoPlayerViewUI {
    
    /// 動態圖示判斷
    var hudIcon: String {
        switch hudType {
        case .brightness: return brightnessIcon
        case .volume: return volumeIcon
        case .progress: return ""
        }
    }
}

// MARK: - 動態圖示判斷
private extension WWSimpleVideoPlayerViewUI {
    
    /// 依音量大小動態更換喇叭圖示
    var volumeIcon: String {
        Level(volume).volumeIconName
    }
    
    /// 依亮度大小動態更換喇叭圖示
    var brightnessIcon: String {
        Level(brightness).brightnessIconName
    }
}

// MARK: - 私有API
private extension WWSimpleVideoPlayerViewUI {
    
    /// 初始化播放器功能
    func initPlayer(url: URL) {
        manager.loadVideo(url: url)
        if isAutoplay { manager.play() }
    }
    
    /// 初始化同步亮度 / 音量
    func initConfigure() {
        
        let currentBrightness = Double(SystemBrightnessManager.shared.currentBrightness)
        brightness = currentBrightness
        baseBrightness = currentBrightness
        
        let currentVolume = Double(SystemVolumeManager.shared.currentVolume)
        volume = currentVolume
        baseVolume = currentVolume
    }
    
    /// 畫面消失後要處理的事件
    func onDisappearAction() {
        hudResetTask?.cancel()
        hudResetTask = nil
        progressResetTask?.cancel()
        progressResetTask = nil
        manager.teardown()
    }
}

// MARK: - 點擊手勢
private extension WWSimpleVideoPlayerViewUI {
    
    /// 暫停播放圖示
    @ViewBuilder
    var playPauseHUDView: some View {
        
        Image(systemName: "play.fill")
            .font(.system(size: 64, weight: .semibold))
            .foregroundStyle(.white)
            .padding(36)
            .background(.black.opacity(0.35))
            .clipShape(Circle())
            .transition(.opacity.combined(with: .scale))
    }
    
    /// 點一下畫面時顯示進度條
    func videoOneTapGesture() -> some Gesture {
        
        TapGesture(count: 1)
            .onEnded {
                showProgress = true
                showProgressBarWithAutoHide()
            }
    }
    
    /// 點兩下畫面時切換播放 / 暫停
    /// - Returns: 可直接掛在 view 上的 TapGesture
    func videoDoubleTapGesture() -> some Gesture {
        
        TapGesture(count: 2)
            .onEnded { manager.isPlaying ? manager.pause() : manager.play() }
    }
    
    /// 顯示進度條 (會自動消失)
    func showProgressBarWithAutoHide() {
        
        progressResetTask?.cancel()
        
        progressResetTask = Task { @MainActor in
            
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            
            showProgress = false
        }
    }
}

// MARK: - 拖動手勢
private extension WWSimpleVideoPlayerViewUI {
    
    /// 定義影片區的拖動手勢
    ///
    /// 使用 `DragGesture(minimumDistance: 10)`：
    /// - minimumDistance: 拖動距離必須大於 10 pixels 才會被識別為拖動
    /// - onChanged: 拖動過程中持續調用 `videoDragGestureOnChanged`
    /// - onEnded: 拖動結束時調用 `videoDragGestureOnEnded`
    ///
    /// - Parameters:
    ///   - screenWidth: 螢幕寬度（用於計算區域分界）
    func videoDragGesture(screenWidth: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { videoDragGestureOnChanged(screenWidth: screenWidth, value: $0) }
            .onEnded { _ in videoDragGestureOnEnded() }
    }
    
    /// 處理拖動過程中的事件（onChanged）
    ///
    /// 主要功能：
    /// 1. 取得螢幕寬度，用於判斷拖動區域（左 / 右 / 中間）
    /// 2. 根據拖動方向和區域，更新拖動狀態（水平快轉 / 垂直調整亮度/音量）
    /// 3. 顯示 HUD（提示視窗），並清除之前的 HUD 計時器
    ///
    /// - Parameters:
    ///   - screenWidth: 螢幕寬度（用於計算區域分界）
    ///   - value: DragGesture.Value，包含拖動距離、起始位置等資訊
    func videoDragGestureOnChanged(screenWidth: CGFloat, value: DragGesture.Value) {
        
        updateDragDirection(value: value, minDistance: 10)
        
        switch currentDirection {
        case .vertical: verticalDirectionAction(screenWidth: screenWidth, value: value)
        case .horizontal: horizontalDirectionAction(screenWidth: screenWidth, value: value)
        case .unknown: break
        }
    }
    
    /// 處理拖動結束時的事件（onEnded）
    ///
    /// 主要功能：
    /// 1. 如果是水平拖動，則執行快轉（seek）到目標時間
    /// 2. 更新基準亮度與音量（用於下次拖動）
    /// 3. 重置拖動方向為 `.unknown`
    /// 4. 設定 HUD 計時器，1 秒後關閉 HUD 並清除縮圖預覽
    func videoDragGestureOnEnded() {
        
        baseBrightness = brightness
        baseVolume = volume
        currentDirection = .unknown
        isHorizontalDragging = false
        
        hudResetTask?.cancel()
        hudResetTask = Task { @MainActor in
            
            try? await Task.sleep(for: .seconds(1.0))
            guard !Task.isCancelled else { return }
            
            showHUD = false
            
            try? await Task.sleep(for: .seconds(0.2))
            guard !Task.isCancelled else { return }
            
            hudType = .brightness
        }
    }
}

// MARK: - 拖動更新
private extension WWSimpleVideoPlayerViewUI {
    
    /// 處理垂直拖動方向的操作（亮度 / 音量）
    ///
    /// 這個函式會：
    /// 1. 根據拖動起始位置判斷屬於哪個區域（左 / 右 / 中間）
    /// 2. 根據不同區域執行對應的操作：
    ///    - 左區（.left）：調整螢幕亮度，並顯示 brightness HUD
    ///    - 右區（.right）：調整系統音量，並顯示 volume HUD
    ///    - 中間（.center）：不做任何處理
    ///
    /// - Parameters:
    ///   - screenWidth: 螢幕寬度（用於計算區域分界）
    ///   - value: DragGesture.Value，包含拖動距離、起始位置等資訊
    func verticalDirectionAction(screenWidth: CGFloat, value: DragGesture.Value) {
        
        switch parseDragZone(screenWidth: screenWidth, value: value) {
        case .left: updateScreenBrightness(value)
        case .right: updateSystemVolume(value)
        case .center: break
        }
    }
    
    /// 處理水平拖曳手勢 (影片預覽進度)
    ///
    /// - Parameters:
    ///   - screenWidth: 可拖曳區域的總寬度，用來換算位移比例
    ///   - value: 目前拖曳手勢的資訊
    func horizontalDirectionAction(screenWidth: CGFloat, value: DragGesture.Value) {
        updateVideoProgress(screenWidth: screenWidth, value: value)
    }
}

// MARK: - 拖動更新
private extension WWSimpleVideoPlayerViewUI {
    
    /// 根據垂直拖動更新螢幕亮度
    ///
    /// 這個函式會：
    /// 1. 用 `baseBrightness` 減去 `value.translation.height` 乘以一個係數（0.003）
    ///    來計算新的亮度值。
    ///    - 向上拖動（translation.height < 0） → newBrightness 變大 → 亮度增加
    ///    - 向下拖動（translation.height > 0） → newBrightness 變小 → 亮度降低
    /// 2. 用 `max(0.0, min(1.0, ...))` 將亮度限制在 0.0 ~ 1.0 之間，避免超出範圍
    /// 3. 將結果寫入 `UIScreen.main.brightness`，實際調整螢幕亮度
    ///
    /// - Parameter value: DragGesture.Value，包含拖動距離等資訊
    func updateScreenBrightness(_ value: DragGesture.Value) {
        
        let newBrightness = baseBrightness - (value.translation.height * 0.003)
        
        hudType = .brightness
        showHUD = true
        
        brightness = max(0.0, min(1.0, newBrightness))
        SystemBrightnessManager.shared.setBrightness(brightness)
    }
    
    /// 根據垂直拖動更新系統音量
    ///
    /// 這個函式的邏輯與 `updateScreenBrightness` 類似：
    /// 1. 用 `baseVolume` 減去 `value.translation.height` 乘以係數（0.003）來計算新的音量值
    ///    - 向上拖動（translation.height < 0） → newVolume 變大 → 音量增加
    ///    - 向下拖動（translation.height > 0） → newVolume 變小 → 音量降低
    /// 2. 用 `max(0.0, min(1.0, ...))` 將音量限制在 0.0 ~ 1.0 之間
    /// 3. 呼叫 `SystemVolumeManager.setVolume` 來設定系統音量
    ///
    /// - Parameter value: DragGesture.Value，包含拖動距離等資訊
    func updateSystemVolume(_ value: DragGesture.Value) {
        
        let newVolume = baseVolume - (value.translation.height * 0.003)
        
        hudType = .volume
        showHUD = true
        
        volume = max(0.0, min(1.0, newVolume))
        SystemVolumeManager.shared.setVolume(Float(volume))
    }
    
    /// 依照拖曳距離計算影片預覽進度
    ///
    /// 第一次進入水平拖曳時，會先記錄當下的播放時間作為拖曳起點，後續再根據手指水平位移換算成進度比例，推算出新的目標時間
    ///
    /// - Parameters:
    ///   - screenWidth: 可拖曳區域的總寬度，用來換算位移比例
    ///   - value: 目前拖曳手勢的資訊
    func updateVideoProgress(screenWidth: CGFloat, value: DragGesture.Value) {
        
        if !isHorizontalDragging {
            isHorizontalDragging = true
            horizontalDragStartTime = manager.currentTime
        }
        
        let ratio = value.translation.width.normalizedDelta(for: screenWidth)
        let delta = manager.duration * ratio
        let target = (horizontalDragStartTime + delta).clamped(to: 0...manager.duration)
        
        hudType = .progress
        showHUD = true
        
        horizontalDragTargetTime = target
        progressText = "\(target.formatTime()) / \(manager.duration.formatTime())"
        manager.seek(to: horizontalDragTargetTime)
    }
    
    /// 根據拖動起始位置，判斷當前屬於哪一個拖動區域（左 / 右 / 中間）
    ///
    /// 通常用在影片播放器中，根據手指在哪個區域開始拖動，來決定這次拖動代表什麼操作：
    /// - 左區：可能是快退 / 向左快轉
    /// - 右區：可能是快進 / 向右快轉
    /// - 中間：可能是普通 seek 或垂直操作（例如滑動列表）
    ///
    /// - Parameters:
    ///   - screenWidth: 螢幕寬度（用於計算 35% 與 65% 的區間）
    ///   - value: DragGesture.Value，包含拖動的起始位置、當前位置等資訊
    /// - Returns: 對應的 DragZone（.left / .right / .center）
    func parseDragZone(screenWidth: CGFloat, value: DragGesture.Value) -> DragZone {
        
        if (value.startLocation.x < screenWidth * 0.35) { return .left }
        if (value.startLocation.x > screenWidth * 0.65) { return .right }
        
        return .center
    }
    
    /// 更新拖動方向（水平快轉 / 垂直操作）
    ///
    /// 這個函式會根據手指拖動時的移動距離，判斷用戶是想做：
    /// - 水平拖動：左右快轉（seek）
    /// - 垂直拖動：可能是滑動列表、調整音量等
    ///
    /// 只有在「尚未決定方向（currentDirection == .unknown）」時才執行判斷，避免在拖動過程中重複設定方向
    ///
    /// - Parameters:
    ///   - value: DragGesture.Value，包含拖動距離、起始位置等資訊
    ///   - minDistance: 最小反應的拖動距離
    func updateDragDirection(value: DragGesture.Value, minDistance: CGFloat) {
        
        guard currentDirection == .unknown else { return }
        
        let horizontalDistance = abs(value.translation.width)
        let verticalDistance = abs(value.translation.height)
        
        guard max(horizontalDistance, verticalDistance) > minDistance else { return }
        currentDirection = (verticalDistance > horizontalDistance) ? .vertical : .horizontal
    }
}

// MARK: - 雙指縮放手勢
private extension WWSimpleVideoPlayerViewUI {
    
    /// 雙指縮放手勢：放大 => 填滿 (裁切)；縮小 => 完整顯示 (黑邊)
    var magnifyGesture: some Gesture {
        
        MagnifyGesture()
            .onEnded { value in
                
                let scale = value.magnification
                let newGravity: AVLayerVideoGravity
                
                if scale > 1.1 {
                    
                    // 放大：fit -> fill -> resize
                    switch videoGravity {
                    case .resizeAspect: newGravity = .resizeAspectFill
                    case .resizeAspectFill: newGravity = .resize
                    default: return
                    }
                } else if scale < 0.9 {
                    
                    // 縮小：resize -> fill -> fit
                    switch videoGravity {
                    case .resize: newGravity = .resizeAspectFill
                    case .resizeAspectFill: newGravity = .resizeAspect
                    default: return
                    }
                } else {
                    return
                }
                
                guard newGravity != videoGravity else { return }
                videoGravity = newGravity
            }
    }
}
