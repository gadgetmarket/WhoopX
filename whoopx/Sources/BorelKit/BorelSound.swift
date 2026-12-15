// Written by Borel. Do not edit: Borel rewrites this file on every build.
import AVFoundation
import Foundation

/// Plays the sounds the person added to this app in Borel's chat. Each plays from the copy built into the app
/// when there is one, and otherwise from its address, fetched once and kept on the phone. Call it from anywhere.
///
///     BorelSound.play("rain", url: "https://...", loop: true)
///     BorelSound.stop("rain")
enum BorelSound {
    /// Plays a sound from the start. loop repeats it until stop; ignoresSilentSwitch lets music or a voice the
    /// person started on purpose play with the ringer off (other sounds follow the switch, as Apple's guidance asks).
    static func play(_ name: String, url: String? = nil, loop: Bool = false, volume: Float = 1, ignoresSilentSwitch: Bool = false) {
        Task { @MainActor in
            BorelSoundPlayers.shared.play(name, url: url, loop: loop, volume: volume, ignoresSilentSwitch: ignoresSilentSwitch)
        }
    }

    /// Fetches a sound ahead of time, so its first play starts at once.
    static func preload(_ name: String, url: String? = nil) {
        Task { @MainActor in BorelSoundPlayers.shared.preload(name, url: url) }
    }

    static func stop(_ name: String) {
        Task { @MainActor in BorelSoundPlayers.shared.stop(name) }
    }

    static func stopAll() {
        Task { @MainActor in BorelSoundPlayers.shared.stopAll() }
    }

    /// For a view's play/pause state (views run on the main actor).
    @MainActor static func isPlaying(_ name: String) -> Bool {
        BorelSoundPlayers.shared.isPlaying(name)
    }
}

/// The players behind BorelSound, kept on the main actor.
@MainActor
final class BorelSoundPlayers {
    static let shared = BorelSoundPlayers()

    private var players: [String: AVAudioPlayer] = [:]
    private var loading: Set<String> = []
    private var wanted: [String: (loop: Bool, volume: Float, ignoresSilentSwitch: Bool)] = [:]

    func play(_ name: String, url: String?, loop: Bool, volume: Float, ignoresSilentSwitch: Bool) {
        wanted[name] = (loop: loop, volume: volume, ignoresSilentSwitch: ignoresSilentSwitch)
        if let player = players[name] ?? localPlayer(name) {
            players[name] = player
            start(player, name: name)
            return
        }
        fetch(name, url: url) { [weak self] player in
            // Only when it is still wanted: stop() while it was fetched means silence.
            if self?.wanted[name] != nil { self?.start(player, name: name) }
        }
    }

    func preload(_ name: String, url: String?) {
        if players[name] != nil { return }
        if let player = localPlayer(name) {
            player.prepareToPlay()
            players[name] = player
            return
        }
        fetch(name, url: url) { player in player.prepareToPlay() }
    }

    func stop(_ name: String) {
        wanted[name] = nil
        players[name]?.stop()
        players[name]?.currentTime = 0
    }

    func stopAll() {
        for name in Array(players.keys) { stop(name) }
    }

    func isPlaying(_ name: String) -> Bool {
        players[name]?.isPlaying ?? false
    }

    private func fetch(_ name: String, url: String?, then: @escaping (AVAudioPlayer) -> Void) {
        guard let url, let remote = URL(string: url), !loading.contains(name) else { return }
        loading.insert(name)
        Task { @MainActor in
            defer { self.loading.remove(name) }
            guard let fetched = try? await URLSession.shared.data(from: remote) else { return }
            let (data, response) = fetched
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) { return }
            guard let player = try? AVAudioPlayer(data: data) else { return }
            try? data.write(to: Self.cacheFile(name), options: .atomic)
            self.players[name] = player
            then(player)
        }
    }

    private func localPlayer(_ name: String) -> AVAudioPlayer? {
        let bundled = Bundle.main.url(forResource: name, withExtension: "mp3", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: "mp3")
        if let bundled, let player = try? AVAudioPlayer(contentsOf: bundled) { return player }
        let cached = Self.cacheFile(name)
        if FileManager.default.fileExists(atPath: cached.path), let player = try? AVAudioPlayer(contentsOf: cached) {
            return player
        }
        return nil
    }

    private static func cacheFile(_ name: String) -> URL {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BorelSounds", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("\(name).mp3")
    }

    private func start(_ player: AVAudioPlayer, name: String) {
        let wish = wanted[name] ?? (loop: false, volume: 1, ignoresSilentSwitch: false)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(wish.ignoresSilentSwitch ? .playback : .ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        player.numberOfLoops = wish.loop ? -1 : 0
        player.volume = wish.volume
        player.currentTime = 0
        player.play()
    }
}
