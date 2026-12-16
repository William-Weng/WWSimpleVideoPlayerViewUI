//
//  AVPlayerView.swift
//  WWSimpleVideoPlayerViewUI
//
//  Created by William.Weng on 2026/7/14.
//

import SwiftUI
import AVKit

/// SwiftUI 包裝 AVPlayerViewController 用來在 SwiftUI 中顯示 AVPlayer 內容
struct AVPlayerView: UIViewControllerRepresentable {
    
    let player: AVPlayer                    // 外部傳入的播放器實例 => 由外層 manager 負責建立、更新與控制
    let showsControls: Bool                 // 是否顯示系統原生播放控制列
    
    var videoGravity: AVLayerVideoGravity   // 影片的縮放與填充模式
    
    /// 建立並回傳 UIKit 的 AVPlayerViewController => SwiftUI 第一次載入時會呼叫這裡
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        return makeViewController(with: player, showsControls: showsControls, videoGravity: videoGravity)
    }
    
    /// SwiftUI 狀態更新時會呼叫這裡 => 當 player 或控制列設定變動時，更新對應屬性
    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        updateViewController(uiViewController)
    }
}

// MARK: - 私有方法
private extension AVPlayerView {
    
    /// 建立並初始化 AVPlayerViewController
    /// - Parameters:
    ///   - player: 要顯示的播放器實例
    ///   - showsControls: 是否顯示系統原生控制列
    ///   - videoGravity: 影片的縮放與填充模式
    /// - Returns: 設定完成的 AVPlayerViewController
    func makeViewController(with player: AVPlayer, showsControls: Bool, videoGravity: AVLayerVideoGravity) -> AVPlayerViewController {
        
        let viewController = AVPlayerViewController()
        
        viewController.player = player
        viewController.showsPlaybackControls = showsControls
        viewController.canStartPictureInPictureAutomaticallyFromInline = true
        viewController.view.backgroundColor = .clear
        viewController.videoGravity = videoGravity
        
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        player.externalPlaybackVideoGravity = videoGravity
        
        return viewController
    }
    
    /// 將 SwiftUI 最新狀態同步到 AVPlayerViewController
    /// - Parameter viewController: 要更新的 AVPlayerViewController
    func updateViewController(_ viewController: AVPlayerViewController){
        
        if viewController.player !== player { viewController.player = player }
        
        if viewController.videoGravity != videoGravity {
            player.externalPlaybackVideoGravity = videoGravity
            viewController.videoGravity = videoGravity
        }
        
        viewController.showsPlaybackControls = showsControls
    }
}
