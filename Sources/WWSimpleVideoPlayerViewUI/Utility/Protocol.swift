//
//  Protocol.swift
//  WWSimpleVideoPlayerViewUI
//
//  Created by William.Weng on 2026/7/14.
//

import Foundation

/// 簡易影片播放器的資料來源協定
public protocol WWSimpleVideoPlayerDataSource: Identifiable, Hashable {
    var url: URL { get }    // 影片的遠端或本地 URL
}
