# Hereafter

A time capsule tied to a place. Bury a photo and a note where you're standing; it only opens when you come back.

SwiftUI · iOS 17+ · MVVM with `@Observable` view models · SwiftData · Core Location · MapKit. No third-party dependencies.

## Screens
1. **Capsule map**: pins for every capsule (padlock = sealed, check = opened) and a *Bury here* button.
2. **Create capsule**: PhotosPicker, note, unlock condition (date or next visit).
3. **Locked capsule**: the blur radius shrinks with distance, plus a warmth bar, an unlock checklist, and *Open* (enabled within 50 m once the time condition is met).
4. **Then vs. Now**: a drag slider wipes between the buried photo and a new one.
5. **Settings**: location status; Debug builds add location/date overrides.

Both capsule screens (3 and 4) have a trash button that deletes the capsule after a confirmation. This works on sealed capsules too, so you can delete one without opening it.

## Design notes
- `LocationService` and `ClockService` are the only sources of "where" and "now". Debug overrides are injected there, so every screen reacts. (`ClockService` rather than `Clock`, to avoid shadowing Swift's `Clock` protocol.)
- Unlock and proximity rules are pure functions in `CapsuleRules.swift`.
- **Next visit** means a later calendar day than the burial, judged by `ClockService`.
- Photos are re-encoded to ≤2048 px JPEG through ImageIO thumbnailing, so 48 MP HEICs are never fully decoded, and they're stored with `.externalStorage`.

## Testing
```sh
xcodebuild test -project Hereafter.xcodeproj -scheme Hereafter \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```
`iPhone 17` ships with both the iOS 26 and iOS 27 runtimes. If your Xcode doesn't have it, substitute any name from `xcrun simctl list devices available` (append `,OS=<version>` if that device only exists on an older runtime).

Unit tests (Swift Testing) cover rules, services, the model, and every view model. UI tests (XCTest) launch with `-uiTesting`, a Debug-only in-memory store with one seeded capsule, and drive map → detail → open → Then vs. Now, deleting a sealed capsule, and the settings override.

The bury UI test taps the system photo picker by position, so it skips itself on simulators where that tap misses (seen on iOS 27) or the photo library is empty.

## Demo tip
In a Debug build: Settings → Override location → *Jump to a capsule*, and Override date to satisfy a date condition.
