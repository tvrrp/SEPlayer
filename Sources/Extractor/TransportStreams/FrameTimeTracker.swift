//
//  FrameTimeTracker.swift
//  SEPlayer
//
//  Created by tvrrp on 30.11.2026.
//

import CoreMedia

/// Tells the times of the frames of an audio stream from the times of its PES packets, which may start in the middle
/// of a frame.
struct FrameTimeTracker {
    /// The time of the frame being read; invalid before the first packet with a time.
    private(set) var time = CMTime.invalid
    /// The time of a packet that started inside a frame: the time of the next frame.
    private var pendingTime = CMTime.invalid

    mutating func reset() {
        time = .invalid
        pendingTime = .invalid
    }

    /// Takes the time of a packet.
    ///
    /// - Parameter isBetweenFrames: Whether the packet starts where a frame may start, rather than inside a frame or
    ///   what may be its sync word.
    mutating func packetStarted(time pesTime: CMTime, isBetweenFrames: Bool) {
        // A packet without a time continues the time of the one before.
        guard pesTime.isNumeric else { return }

        if isBetweenFrames {
            time = pesTime
            pendingTime = .invalid
        } else {
            pendingTime = pesTime
        }
    }

    /// Moves on to the frame after the one being read, which lasted `duration`.
    mutating func frameEnded(duration: CMTime) {
        // Some muxers give a packet the time of the frame it starts inside, not of the next one.
        if pendingTime == time {
            pendingTime = .invalid
        }
        time = time + duration
        applyPendingTime()
    }

    /// Takes the time of a packet that started inside the bytes just read, when a frame can start after them: the
    /// next frame starts in that packet.
    mutating func applyPendingTime() {
        guard pendingTime.isNumeric else { return }

        time = pendingTime
        pendingTime = .invalid
    }
}
