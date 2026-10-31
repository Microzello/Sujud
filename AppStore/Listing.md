# Sujud: App Store listing

Copy these into App Store Connect. The character counts are within Apple's limits.

## App Information

| Field | Value |
|---|---|
| Subtitle (30 max) | Simple prayer times & Qibla |
| Primary category | Lifestyle |
| Secondary category | Reference |
| Content rights | No, it does not contain, show, or access third-party content |
| Age rating | Answer "None" or "No" to every question. The result is 4+ |
| Privacy Policy URL | https://github.com/Microzello/Sujud/blob/main/AppStore/PrivacyPolicy.md |

## Pricing and Availability

Free, in all countries. If China mainland is selected, Apple asks for an ICP filing number. Deselect it unless you have one.

## App Privacy

Choose **"No, we do not collect data from this app"**. The label then reads **Data Not Collected**. Location is used and saved only on the device (and the paired Apple Watch), and Apple doesn't count that as collection.

## Version 1.0

**Promotional text** (170 max)

> Prayer times for wherever you are. Offline, private, and nothing extra.

**Description**

> Prayer times for where you are, and nothing else.
>
> Sujud shows today's six times (Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha) with a countdown to the next prayer.
>
> • Use your current location, or choose any place on the map.
> • Every time is calculated on your device, even offline.
> • No accounts, ads, or tracking. Your location stays on your devices.
> • A notification at each prayer time.
> • Widgets for the Home Screen and Lock Screen.
> • Tap a prayer to follow its countdown in a Live Activity.
> • Qibla compass on devices with a compass.
> • An Apple Watch app and complications.
> • On the Mac, a full-screen countdown on a black screen.
> • On Apple TV, the countdown on a black screen, with today's times a click away.
> • Follows your device's language and 12- or 24-hour time.
>
> To choose a calculation method, go to Settings › Apps › Sujud. Muslim World League is the default. ISNA, Egypt, Makkah (Umm al-Qura), Karachi, Tehran, Jafari, France, Russia and Singapore are also available, each with Standard or Hanafi Asr.

**Keywords** (100 max, 96 used)

```
salah,salat,namaz,muslim,islam,islamic,fajr,dhuhr,asr,maghrib,isha,ramadan,mosque,compass,widget
```

**Support URL**: https://github.com/Microzello/Sujud

**Copyright**: 2026 Omar Ahmed

## Apple TV

**Promotional text** (170 max)

> The countdown to the next prayer, on your TV. Offline, private, and nothing extra.

**Description**

> Prayer times for where you are, and nothing else.
>
> Sujud shows the countdown to the next prayer in white on a black screen. Press Select to slide it aside and see today's six times (Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha), and press it again to go back.
>
> • Works offline. Every time is calculated on your Apple TV.
> • No accounts, ads, or tracking. Your location never leaves your Apple TV.
> • Uses your Apple TV's location, or any city you choose.
> • Pure black around the countdown, which moves slightly every minute to protect OLED TVs.
> • Stays on screen instead of the screen saver while it's open.
> • Follows your Apple TV's language and 12 or 24 hour time.
>
> To choose a calculation method, go to Settings › Apps › Sujud. Muslim World League is the default. ISNA, Egypt, Makkah (Umm al-Qura), Karachi, Tehran, Jafari, France, Russia and Singapore are also available, each with Standard or Hanafi Asr.
>
> Also on iPhone, iPad, Apple Watch and Mac, with widgets, notifications and a Qibla compass.

**Keywords** (100 max, 97 used): the iPhone's, with `countdown,clock` in place of `compass,widget`, which the TV doesn't have.

```
salah,salat,namaz,muslim,islam,islamic,fajr,dhuhr,asr,maghrib,isha,ramadan,mosque,countdown,clock
```

## App Review Information

Sign-in required: **No**.

**Notes**

> Sujud has no account. Location Services are optional. On first launch Sujud opens a map and asks for location access. If access is allowed, it uses the current location and closes the map. If access is denied, move the map so the pin is on any place and tap the checkmark (top right). The map button at the bottom right of the tab bar (bottom right of the window on Mac) changes the location later. The location button at the top left of the map uses the current location. Prayer times, widgets, notifications and the Qibla compass all work with a location chosen on the map.
>
> • The calculation method is in the Settings app under Apps › Sujud. On the Mac it is in Sujud › Settings.
> • Tap any prayer in the list to start a Live Activity countdown on the Lock Screen and in the Dynamic Island.
> • The Qibla tab appears only on devices with a compass.
> • Widgets: Lock Screen (gauge, rectangular, inline) and Home Screen (small, medium, large).
> • The Apple Watch app includes complications.
> • Mac: the button at the bottom left of the window (or View › Full-Screen Countdown, ⇧⌘F) turns every display black and shows the countdown to the next prayer, with the pointer hidden. Press any key or click to close it.
> • Apple TV: Sujud opens to the countdown to the next prayer. Press Select to show today's times beside it, and again to hide them. Location Services are optional: if access is declined, choose Choose City and search for any city with the on-screen keyboard. While a city chosen this way is in use, swipe down on the countdown to reveal Choose City and change it.

## Screenshots

These are in `Screenshots/`, at the exact sizes App Store Connect asks for, as RGB PNGs with no alpha channel. Drag each set into its slot in order:

- iPhone with Dynamic Island, medium display (1206 × 2622): `iPhone 6.3 - 1 Dark`, `iPhone 6.3 - 2 Light`, `iPhone 6.3 - 3 Map`, `iPhone 6.3 - 4 Widgets`, `iPhone 6.3 - 5 Settings`
- If App Store Connect asks for a large display instead, the same five are in `iPhone 6.9` (1320 × 2868), the original simulator size

`4 Widgets` is two simulator screenshots taken seconds apart, split by a black bar: the bottom half of the Lock Screen (the Live Activity and the Lock Screen widgets) above the top half of the Today View (the medium widget, and the Live Activity in the Dynamic Island). The Lock Screen's "Swipe up to open" hint is painted out.
- iPad 13" Display (2064 × 2752): `iPad 13 - 1 Dark`, `iPad 13 - 2 Light`, `iPad 13 - 3 Map`
- Apple Watch (416 × 496): `Apple Watch - 1`
- Mac (2880 × 1800): `Mac - 1`
- Apple TV (3840 × 2160): `Apple TV - 1` (the countdown), `Apple TV - 2` (with today's times)

The Qibla screen isn't included because the simulator on this Intel Mac draws the 🕋 marker as "?".
