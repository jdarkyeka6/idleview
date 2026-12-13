# IdleView
Native iOS 17+ desktop companion for iPhone and iPad.

## Build
On macOS install Xcode and XcodeGen (`brew install xcodegen`), run `xcodegen generate`, open IdleView.xcodeproj and select a signing team.

## Features
Four persistent dashboard modes (Clock, Music, Battery, All), charging-aware battery ring, photo wallpapers, foreground keep-awake, night mode, pixel shifting, device battery and Spotify playback developer preview.

## Spotify
The preview accepts a temporary user-authorized Spotify access token with user-read-playback-state and user-modify-playback-state scopes. Tokens are held in memory only. Full OAuth login and token refresh are not implemented. Premium and API eligibility requirements apply. Never commit tokens.

## Limitations
No device or simulator compilation has been verified. Watch, AirPods and PC telemetry are not implemented. Pixel shifting does not eliminate burn-in. Keep system brightness low. Always-on works only while the app is foregrounded.
