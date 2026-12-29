# Sujud

Prayer times for where you are, and nothing else. [Get it on the App Store](https://apps.apple.com/app/id6818412147) for iPhone, iPad, Apple Watch, Mac and Apple TV.

<p>
  <img src="AppStore/Screenshots/iPhone%206.3%20-%201%20Dark.png" width="32%" alt="Today's six times, under the countdown to Maghrib">
  <img src="AppStore/Screenshots/iPhone%206.3%20-%205%20Widgets.png" width="32%" alt="The Live Activity and widgets on the Lock Screen and Home Screen">
  <img src="AppStore/Screenshots/iPhone%206.3%20-%203%20Qibla.png" width="32%" alt="The Qibla compass">
</p>

- Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha, with a countdown to the next one
- Uses your current location, or any place you choose on the map
- Every time is calculated on the device, even offline, and nothing is collected
- Notifications, widgets, Live Activities and a Qibla compass
- Send the next prayer in Messages. The link opens an App Clip, so nobody needs to install anything
- A countdown in the Mac's menu bar, and a full-screen one on the Mac and Apple TV

It uses the Muslim World League's calculation method unless you pick another in Settings › Apps › Sujud.

<p>
  <img src="AppStore/Screenshots/iPhone%20Duo%20-%201%20Open%20Dark.png" width="34%" alt="iPhone Duo, with the times beside the compass">
  <img src="AppStore/Screenshots/Apple%20TV%20-%202.png" width="42%" alt="Apple TV, with the countdown beside today's times">
  <img src="AppStore/Screenshots/Apple%20Watch%20-%201.png" width="20%" alt="Apple Watch">
</p>

The rest of the screenshots are in [AppStore/Screenshots](AppStore/Screenshots).

These two loops were made for the App Store page. Click one to download the full video.

<p>
  <a href="https://github.com/Microzello/Sujud/raw/main/AppStore/Artwork/Header.mp4"><img src="AppStore/Artwork/Header.webp" width="59%" alt="The sun going through a day along its path, slowing down at sunset"></a>
  <a href="https://github.com/Microzello/Sujud/raw/main/AppStore/Artwork/Search%20Results.mp4"><img src="AppStore/Artwork/Search%20Results.webp" width="38%" alt="The same day with the countdown beside the six times"></a>
</p>

## Building it

Open `Sujud.xcodeproj` in Xcode 27.3 and run the `Sujud` scheme, or `SujudTV` for Apple TV. There's nothing else to install. It runs in the simulator as it is. For your own device, change the team and the `com.omarahmed.sujud` identifiers to yours.

It needs iOS 26, watchOS 26, macOS 15 or tvOS 17.

## Support

Email [omar@omarconsultancy.com](mailto:omar@omarconsultancy.com) or [open an issue](https://github.com/Microzello/Sujud/issues). There's also a [privacy policy](AppStore/PrivacyPolicy.md), which is short.

## License

[MIT](LICENSE). The prayer time calculations are ported from [praytime.js](https://praytimes.org), also MIT ([notices](THIRD_PARTY_NOTICES.md)).
