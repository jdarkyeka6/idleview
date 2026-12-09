import Foundation
import Combine

struct Playback: Decodable {
    struct Device: Decodable { let name: String? }
    struct Artist: Decodable { let name: String }
    struct Artwork: Decodable { let url: URL }
    struct Album: Decodable { let images: [Artwork] }
    struct Track: Decodable {
        let name: String
        let artists: [Artist]
        let album: Album?
        let duration_ms: Int
    }
    let item: Track?
    let device: Device?
    let progress_ms: Int?
    let is_playing: Bool
}
@MainActor final class Spotify: ObservableObject {
    @Published var token = ""
    @Published var playback: Playback?
    @Published var status = ""
    func disconnect() { token = ""; playback = nil; status = "" }
    private func request(_ path: String, method: String = "GET") async throws -> (Data, Int) {
        var req = URLRequest(url: URL(string:"https://api.spotify.com/v1/me/player" + path)!)
        req.httpMethod = method
        req.setValue("Bearer " + token.trimmingCharacters(in:.whitespacesAndNewlines),forHTTPHeaderField:"Authorization")
        let (data,response) = try await URLSession.shared.data(for:req)
        return (data,(response as? HTTPURLResponse)?.statusCode ?? 0)
    }
    func refresh() async {
        guard !token.isEmpty else { return }
        let activeToken = token
        do {
            let (data,code) = try await request("")
            guard token == activeToken else { return }
            if code == 200 { playback = try JSONDecoder().decode(Playback.self,from:data); status = "" }
            else if code == 204 { playback = nil; status = "No active playback" }
            else { playback = nil; status = "Spotify HTTP \(code)" }
        } catch { status = "Playback unavailable" }
    }
    func control(_ action: String, method: String = "PUT") async {
        guard !token.isEmpty else { return }
        do {
            let (_,code) = try await request("/" + action,method:method)
            if (200..<300).contains(code) { await refresh() }
            else { status = "Playback command failed (\(code))" }
        } catch { status = "Connection failed" }
    }
}
