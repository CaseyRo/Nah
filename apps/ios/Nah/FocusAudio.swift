import AVFoundation

/// "0:17" from whole seconds.
nonisolated func clipTime(_ seconds: Int) -> String { "\(seconds / 60):\(String(format: "%02d", seconds % 60))" }

nonisolated private func routeReason(_ n: Notification) -> AVAudioSession.RouteChangeReason? {
    (n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt).flatMap(AVAudioSession.RouteChangeReason.init)
}

/// One clip playing in focus or in a composer: the voice file or a song's streamed preview. It is created idle; `run` makes the player
/// (so nothing is fetched before the tap), polls it, and stops it when the view goes.
@Observable final class FocusPlayer {
    private(set) var elapsed = 0.0
    private(set) var duration = 0.0
    private(set) var playing = false
    /// The clip has loaded and can be heard.
    private(set) var ready = false
    /// The clip is missing or would not load.
    private(set) var failed = false
    @ObservationIgnored private var player: AVPlayer?
    /// This clip has the audio session, so other apps' audio is held back.
    @ObservationIgnored private(set) var holdsAudio = false

    /// How much has played, 0 to 1; whole seconds under Reduce Motion so the waveform fills once a second.
    func played(whole: Bool) -> Double { duration > 0 ? (whole ? elapsed.rounded(.down) : elapsed) / duration : 0 }

    func run(url: URL?, fallback: Double, autoplay: Bool) async {
        (failed, ready, playing, elapsed) = (false, false, false, 0)  // one player plays one take after another
        guard let url else { failed = true; return }
        duration = fallback
        let item = AVPlayerItem(asset: AVURLAsset(url: url))
        let p = AVPlayer(playerItem: item)
        #if targetEnvironment(simulator)
        p.isMuted = true  // test runs would play out loud on the Mac someone is working at
        #endif
        player = p
        try? AVAudioSession.sharedInstance().setCategory(.playback)  // heard with the silent switch on
        // HIG playing-audio: unplugging the headphones pauses at once, it never carries on out loud.
        let unplugged = Task {
            for await reason in NotificationCenter.default.notifications(named: AVAudioSession.routeChangeNotification).map(routeReason)
            where reason == .oldDeviceUnavailable { pause() }
        }
        defer { unplugged.cancel() }
        if autoplay { toggle() }
        var measured = false
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(50))
            if !measured, item.status == .readyToPlay, item.duration.seconds > 0 { duration = item.duration.seconds; measured = true }
            if item.status == .readyToPlay { ready = true }
            if item.status == .failed { failed = true; pause(); return }  // the session goes back at once
            let t = p.currentTime().seconds
            elapsed = t.isFinite ? min(max(t, 0), duration) : 0
            playing = p.timeControlStatus != .paused  // a call or Siri pauses it from outside
            if !playing, duration > 0, elapsed >= duration - 0.1 { release(); await p.seek(to: .zero); elapsed = 0 }
        }
        p.pause()
        release()
    }

    func toggle() {
        guard let player, !failed else { return }
        if player.timeControlStatus == .paused {
            try? AVAudioSession.sharedInstance().setActive(true)
            holdsAudio = true
            player.play(); playing = true
        } else {
            pause()
        }
    }

    func pause() { player?.pause(); playing = false; release() }

    /// HIG playing-audio: after temporary audio, other apps are told they can resume. Only by the clip that took the session.
    private func release() {
        guard holdsAudio else { return }
        holdsAudio = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
