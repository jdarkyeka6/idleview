import SwiftUI
import UIKit
import PhotosUI

@main struct IdleViewApp: App {
    var body: some Scene { WindowGroup { Dashboard() } }
}
struct Dashboard: View {
    @Environment(\.scenePhase) var phase
    @AppStorage("night") var night = false
    @AppStorage("awake") var awake = true
    @AppStorage("shift") var shift = true
    @AppStorage("format24") var format24 = true
    @AppStorage("theme") var theme = "Black"
    @AppStorage("dim") var dim = 0.8
    @AppStorage("dashboardMode") var mode = "All"
    @State var settings = false
    @State var photo: PhotosPickerItem?
    @State var wallpaper: UIImage?
    @StateObject var spotify = Spotify()
    var photoURL: URL { URL.documentsDirectory.appending(path: "background.jpg") }
    var body: some View {
        GeometryReader { g in
            ZStack {
                background.ignoresSafeArea()
                TimelineView(.periodic(from: .now, by: 1)) { t in
                    let wide = g.size.width > g.size.height
                    let layout = wide ? AnyLayout(HStackLayout(spacing: 24)) : AnyLayout(VStackLayout(spacing: 24))
                    let minute = floor(t.date.timeIntervalSince1970 / 60)
                    layout {
                        if mode == "Clock" || mode == "All" || night { VStack {
                            Text(t.date.formatted(.dateTime.weekday(.wide).day().month(.wide))).font(.headline)
                            Text(t.date.formatted(.dateTime.hour(format24 ? .twoDigits(amPM: .omitted) : .defaultDigits(amPM: .abbreviated)).minute(.twoDigits)))
                                .font(.system(size: min(g.size.width * (wide && !night ? 0.21 : 0.3), 160), weight: .light, design: .rounded))
                                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.35)
                        }.frame(maxWidth: .infinity) }
                        if !night && (mode == "Music" || mode == "All") { music.frame(maxWidth: 360) }
                        if !night && mode == "Battery" { batteryPanel }
                    }.padding(.horizontal, 30).padding(.vertical, 64).offset(x: shift ? sin(minute)*5 : 0,y: shift ? cos(minute)*5 : 0).opacity(dim)
                }
                VStack {
                    HStack {
                        Text("IDLEVIEW").font(.caption).tracking(4)
                        Spacer()
                        Button { settings = true } label: { Image(systemName: "gearshape").font(.title2).padding(8) }.accessibilityLabel("Settings")
                    }
                    Spacer()
                    if !night { Picker("Dashboard", selection: $mode) { ForEach(["Clock", "Music", "Battery", "All"], id: \.self) { Text($0) } }.pickerStyle(.segmented).frame(maxWidth: 420) }
                    if mode == "All" && !night { TimelineView(.periodic(from: .now, by: 15)) { _ in
                        let level = UIDevice.current.batteryLevel
                        Label(level >= 0 ? "Device  \(Int(level*100))%" : "Battery unavailable", systemImage: "battery.75percent")
                    }.font(.footnote) }
                }.padding(16).opacity(dim)
            }
        }.foregroundStyle(night ? Color.red : Color.white).preferredColorScheme(.dark)
        .sheet(isPresented: $settings) { preferences }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            UIApplication.shared.isIdleTimerDisabled = awake && phase == .active
            wallpaper = UIImage(contentsOfFile: photoURL.path)
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: phase) { _, p in UIApplication.shared.isIdleTimerDisabled = awake && p == .active }
        .onChange(of: awake) { _, a in UIApplication.shared.isIdleTimerDisabled = a && phase == .active }
        .task {
            while !Task.isCancelled {
                if phase == .active { await spotify.refresh() }
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }
    @ViewBuilder var background: some View {
        if night { Color.black }
        else if theme == "Photo", let wallpaper {
            GeometryReader { g in Image(uiImage: wallpaper).resizable().scaledToFill().frame(width:g.size.width,height:g.size.height).clipped().overlay(.black.opacity(0.45)) }
        } else if theme == "Twilight" { LinearGradient(colors: [.black,.indigo,.purple],startPoint:.topLeading,endPoint:.bottomTrailing) }
        else { Color.black }
    }
    var batteryPanel: some View {
        TimelineView(.periodic(from: .now, by: 5)) { _ in
            let level = UIDevice.current.batteryLevel
            let charging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
            VStack(spacing: 12) {
                ZStack {
                    Circle().stroke(.white.opacity(0.12), lineWidth: 12)
                    Circle().trim(from: 0, to: CGFloat(max(0, level))).stroke(charging ? Color.green : Color.white, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                    VStack {
                        Image(systemName: charging ? "bolt.fill" : "battery.75percent").foregroundStyle(charging ? Color.green : Color.white)
                        Text(level >= 0 ? "\(Int(level * 100))%" : "Unavailable").font(.system(size: 40, weight: .light, design: .rounded)).monospacedDigit()
                    }
                }.frame(width: 145, height: 145)
                Text(UIDevice.current.model).font(.headline)
                Text(charging ? "Charging" : "Battery").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
    var music: some View {
        VStack(spacing: 12) {
            if let p = spotify.playback {
                HStack {
                    AsyncImage(url:p.item?.album?.images.first?.url) { i in i.resizable().scaledToFit() } placeholder: { Color.gray.opacity(0.2) }.frame(width:64,height:64).clipShape(RoundedRectangle(cornerRadius:10))
                    VStack(alignment:.leading) {
                        Text(p.item?.name ?? "Unknown track").font(.headline)
                        Text(p.item?.artists.map(\.name).joined(separator:", ") ?? "").font(.caption)
                        Text(p.device?.name ?? "Spotify").font(.caption).foregroundStyle(.green)
                    }
                    Spacer(minLength:0)
                }
                ProgressView(value:Double(p.progress_ms ?? 0),total:Double(max(1,p.item?.duration_ms ?? 1))).tint(.green)
                HStack(spacing:28) {
                    Button { Task { await spotify.control("previous",method:"POST") } } label: { Image(systemName:"backward.fill") }
                    Button { Task { await spotify.control(p.is_playing ? "pause" : "play") } } label: { Image(systemName:p.is_playing ? "pause.circle.fill" : "play.circle.fill").font(.largeTitle) }
                    Button { Task { await spotify.control("next",method:"POST") } } label: { Image(systemName:"forward.fill") }
                }.font(.title2)
            } else {
                Image(systemName:"music.note").font(.largeTitle)
                Text("Spotify")
                Button("Open Spotify") { if let u = URL(string:"https://open.spotify.com") { UIApplication.shared.open(u) } }
                Button("Connection settings") { settings = true }
            }
            if !spotify.status.isEmpty { Text(spotify.status).font(.caption) }
        }.padding(18).background(.white.opacity(0.08),in:RoundedRectangle(cornerRadius:24))
    }
    var preferences: some View {
        NavigationStack {
            Form {
                Section("Display") {
                    Toggle("Keep awake",isOn:$awake)
                    Toggle("Night mode",isOn:$night)
                    Toggle("24-hour time",isOn:$format24)
                    Toggle("Pixel shifting",isOn:$shift)
                    Picker("Background",selection:$theme) { ForEach(["Black","Twilight","Photo"],id:\.self) { Text($0) } }
                    PhotosPicker("Choose photo",selection:$photo,matching:.images)
                    Slider(value:$dim,in:0.1...1) { Text("Content brightness") }
                }
                Section("Spotify developer preview") {
                    SecureField("Temporary access token",text:$spotify.token).autocorrectionDisabled().textInputAutocapitalization(.never)
                    Button("Connect") { Task { await spotify.refresh() } }
                    Button("Disconnect") { spotify.disconnect() }
                    Text("Use only your own authorized token. Full account sign-in is not implemented.").font(.caption)
                }
            }.navigationTitle("IdleView").toolbar { ToolbarItem(placement:.confirmationAction) { Button("Done") { settings = false } } }
        }.onChange(of:photo) { _, item in
            Task {
                if let item, let data = try? await item.loadTransferable(type:Data.self), let image = UIImage(data:data), let jpg = image.jpegData(compressionQuality:0.8) {
                    do { try jpg.write(to:photoURL,options:.atomic); wallpaper = image; theme = "Photo" } catch { }
                }
            }
        }
    }
}
