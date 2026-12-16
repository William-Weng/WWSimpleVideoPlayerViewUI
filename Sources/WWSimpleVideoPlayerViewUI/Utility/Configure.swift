//
//  WWSimpleVideoPlayerConfigure.swift
//  WWSimpleVideoPlayerViewUI
//
//  Created by William.Weng on 2026/7/15.
//

import Foundation
import SwiftUI

/// 影片播放器的自訂設定 (用來集中管理進度條樣式與縮圖擷取參數)
public struct WWSimpleVideoPlayerConfigure {
    
    let thumb: Image
    let mainColor: Color
    let thumbnailStep: TimeInterval
    let thumbnailSize: CGSize
    let textColor: Color
    let progressBarColor: Color
    
    /// 初始化
    /// - Parameters:
    ///   - thumb: 進度條上的拖曳按鈕圖示（例如：圓點、自訂圖示）
    ///   - mainColor: 已播放進度條的顏色（代表目前播放進度走過的區域）
    ///   - thumbnailStep: 縮圖擷取步進秒數 (例如：5.0 代表 0~5 抓 0 秒、5~10 抓 5 秒)
    ///   - thumbnailSize: 縮圖預期輸出尺寸 (用來限制 AVAssetImageGenerator 的 maximumSize)
    ///   - textColor: 播放器上文字 (例如時間標籤) 的顏色
    ///   - progressBarColor: 進度條背景軌道的顏色 (尚未播放的區域)
    public init(thumb: Image, mainColor: Color, thumbnailStep: TimeInterval, thumbnailSize: CGSize, textColor: Color, progressBarColor: Color) {
        self.thumb = thumb
        self.mainColor = mainColor
        self.thumbnailStep = thumbnailStep
        self.thumbnailSize = thumbnailSize
        self.textColor = textColor
        self.progressBarColor = progressBarColor
    }
}

// MARK: - 公開屬性
extension WWSimpleVideoPlayerConfigure {
    
    /// 提供內建的預設進度條配置樣式
    ///
    /// 預設樣式包含：
    /// - `thumb`: 系統內建的圓點圖示 (`circle.fill`)
    /// - `mainColor`: 白色 (`.white`)
    /// - `thumbnailStep`: 每 5 秒擷取一張縮圖
    /// - `thumbnailSize`: 240 x 136 (約 16:9)
    /// - `textColor`: 70% 不透明度的白色 (`.white.opacity(0.7)`)
    /// - `progressBarColor`: 40% 不透明度的黑色 (`.black.opacity(0.4)`)
    public static var `default`: Self {
        .init(
            thumb: .init(systemName: "circle.fill"),
            mainColor: .white,
            thumbnailStep: 5.0,
            thumbnailSize: .init(width: 240, height: 136),
            textColor: .white.opacity(0.7),
            progressBarColor: .black.opacity(0.4)
        )
    }
}
