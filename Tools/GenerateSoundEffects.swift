#!/usr/bin/env swift
import Foundation
import AVFoundation

// Daily Actions の Done 効果音 4 種類を生成する。
// 使い方:  swift Tools/GenerateSoundEffects.swift <出力ディレクトリ>
//
// 生成: done_base.caf, done_streak2.caf, done_streak5.caf, done_weekly.caf

let arguments = CommandLine.arguments
guard arguments.count == 2 else {
    print("Usage: swift Tools/GenerateSoundEffects.swift <output-directory>")
    exit(1)
}

let outputDir = (arguments[1] as NSString).expandingTildeInPath
let outputURL = URL(fileURLWithPath: outputDir, isDirectory: true)
try? FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

let sampleRate: Double = 44100
let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 1, interleaved: false)!

/// 1音を AVAudioPCMBuffer として生成（簡易 ADSR エンベロープ付き）
func makeTone(frequency: Double, durationMs: Int) -> AVAudioPCMBuffer {
    let frameCount = AVAudioFrameCount(sampleRate * Double(durationMs) / 1000.0)
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
    buffer.frameLength = frameCount

    let channel = buffer.floatChannelData![0]
    let totalFrames = Int(frameCount)
    let attack = max(1, totalFrames / 20)        // 5%
    let release = max(1, totalFrames / 4)        // 25%
    let releaseStart = totalFrames - release

    for i in 0..<totalFrames {
        let t = Double(i) / sampleRate
        let envelope: Float
        if i < attack {
            envelope = Float(i) / Float(attack)
        } else if i >= releaseStart {
            envelope = Float(totalFrames - i) / Float(release)
        } else {
            envelope = 1.0
        }
        // ベル風: 基音 + 倍音のミックス
        let fundamental = sin(2.0 * .pi * frequency * t)
        let overtone = 0.3 * sin(2.0 * .pi * frequency * 2.0 * t)
        let sample = Float(fundamental + overtone) * envelope * 0.45
        channel[i] = sample
    }
    return buffer
}

/// 複数の音を順に並べて 1 つの buffer に結合
func concatBuffers(_ buffers: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer {
    let total = buffers.reduce(AVAudioFrameCount(0)) { $0 + $1.frameLength }
    let combined = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: total)!
    combined.frameLength = total

    let dst = combined.floatChannelData![0]
    var offset = 0
    for buf in buffers {
        let src = buf.floatChannelData![0]
        for i in 0..<Int(buf.frameLength) {
            dst[offset + i] = src[i]
        }
        offset += Int(buf.frameLength)
    }
    return combined
}

/// AVAudioPCMBuffer を .caf ファイルに書き出す
func writeBuffer(_ buffer: AVAudioPCMBuffer, to url: URL) throws {
    let settings: [String: Any] = [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: sampleRate,
        AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false
    ]
    let file = try AVAudioFile(forWriting: url, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
    try file.write(from: buffer)
}

// 音階（Hz）
let c5 = 523.25
let e5 = 659.25
let g5 = 783.99
let c6 = 1046.50

let tones: [(name: String, notes: [(freq: Double, ms: Int)])] = [
    ("done_base",     [(c5, 120)]),
    ("done_streak2",  [(c5, 90), (e5, 120)]),
    ("done_streak5",  [(c5, 80), (e5, 80), (g5, 130)]),
    ("done_weekly",   [(c5, 80), (e5, 80), (g5, 80), (c6, 160)])
]

for tone in tones {
    let buffers = tone.notes.map { makeTone(frequency: $0.freq, durationMs: $0.ms) }
    let combined = concatBuffers(buffers)
    let url = outputURL.appendingPathComponent("\(tone.name).caf")
    do {
        try writeBuffer(combined, to: url)
        print("Generated: \(url.path)")
    } catch {
        print("Error writing \(tone.name): \(error)")
        exit(2)
    }
}
print("Done.")
