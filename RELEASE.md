# Vision HR — reliz qo'llanmasi

Bu fayl 2026-11-30 da Play Console'dan **tekshirib olingan** faktlarga asoslangan.

## Tasdiqlangan holat

| Nima | Qiymat |
|---|---|
| Play developer akkaunt | Salomhayot (`walmartworldwide.llc@gmail.com` ostida) |
| Play package nomi | `com.visionhr.hr_mobile` — repodagi `applicationId` bilan mos |
| Play'dagi joriy reliz | **versionCode 7, versionName 1.0.2** (21-aprel 2026) |
| Play App Signing | **Yoqilgan** — asl imzolash kalitini Google saqlaydi |
| Upload key | Lokal `android/app/visionhr.jks`, alias `visionhr` |
| App Store Connect | Ilova yaratildi: **Vision HR**, App ID `6840971507`, Team `JTKYT5PCT9` (Saeed Mahmood) |
| Keyingi reliz | **1.0.4+9** — liveness (yuz tasdiqlash) tuzatishi bilan; 1.0.3 iOS'ga yuklanmaydi |

Play App Signing yoqilgani muhim: upload key yo'qolsa ham ilova boy berilmaydi —
Play Console → App signing → Upload key → **Request reset** orqali yangisini qo'yish mumkin
(Google tasdig'i ~2 ish kuni).

## Android: imzolangan AAB

Parollarni hech qachon buyruq tarixiga yoki repoga yozmang. Terminalda:

```sh
cd ~/projects/vision-hr/hr-mobile
export VISIONHR_KEYSTORE_PATH="$PWD/android/app/visionhr.jks"
export VISIONHR_KEY_ALIAS=visionhr
read -rs "VISIONHR_KEY_PASSWORD?Key password: " && echo && export VISIONHR_KEY_PASSWORD
read -rs "VISIONHR_STORE_PASSWORD?Store password: " && echo && export VISIONHR_STORE_PASSWORD
flutter build appbundle --release
```

Natija: `build/app/outputs/bundle/release/app-release.aab`

### Kalit to'g'riligini oldindan tekshirish

```sh
keytool -list -v -keystore android/app/visionhr.jks -alias visionhr | grep -A1 "SHA256:"
```

Chiqqan SHA-256 ni Play Console → App signing → **Upload key** → "SHA-256 certificate
fingerprint" bilan solishtiring. Mos kelsa — build yuklanadi.

### Play Console'ga yuklash

1. Play Console → Vision HR → Production → **Create new release**
2. `app-release.aab` ni yuklang (versionCode 8 bo'lishi kerak)
3. Release notes yozing
4. **Review release** → Rollout

## Codemagic — bulutli build (Xcode'siz yo'l)

[codemagic.yaml](codemagic.yaml) ikkita workflow beradi. iOS build Codemagic'ning
macOS mashinasida bajariladi, shuning uchun lokal Mac'da Xcode kerak emas.

| Workflow | Nima qiladi | Qayerga tushadi |
|---|---|---|
| `android-release` | Imzolangan AAB, versionCode Play'dagidan avtomat oshadi | Play **internal** trek |
| `ios-release` | Imzolangan IPA | **TestFlight** |

Ikkalasi ham ataylab oxirgi qadamda to'xtaydi: Play'da `internal` → `production` ga
"promote" qilish va App Store'ga yuborish qo'lda tasdiqlanadi.

### Sozlash (bir marta, Codemagic UI'da)

Parollarni men so'ramayman — hammasini o'zingiz Codemagic interfeysiga kiritasiz.

1. **Repo ulash** — codemagic.io → Add application → GitHub → `xushnudbek20/visionhr-mobile`
2. **Android keystore** — Teams → Code signing identities → Android keystores:
   - Reference name: `visionhr` (yaml shu nomni kutadi)
   - Fayl: `android/app/visionhr.jks`, alias `visionhr`
   - Parollar: git tarixidagi `cb35bcc` commitidan olasiz (pastga qarang)
3. **Google Play API** — Play Console → Setup → API access → service account yarating,
   JSON kalitni oling. Codemagic → Environment variables → guruh `google_play`,
   o'zgaruvchi nomi `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS`, **Secure** belgilang.
4. **App Store Connect API kaliti** — App Store Connect → Users and Access →
   Integrations → App Store Connect API → yangi kalit (Admin yoki App Manager).
   Codemagic → Teams → Integrations → App Store Connect, nomi **`VisionHR ASC Key`**
   (yaml shu nomni kutadi). Issuer ID, Key ID va `.p8` faylni kiritasiz.
5. ~~Bundle ID va ilova~~ — bajarildi: `uz.visionhr.mobile` ro'yxatdan o'tkazildi,
   App Store Connect'da **Vision HR** (App ID `6840971507`) yaratildi.
   `APP_STORE_APP_ID` allaqachon `codemagic.yaml` da.

### Keystore parolini topish

Parol `cb35bcc` commitida ochiq qolgan (repo public — shuning uchun uni
almashtirish kerak, pastga qarang):

```sh
git show cb35bcc:android/app/build.gradle.kts | sed -n '24,27p'
```

> ⚠️ Bu parol GitHub'da ommaviy tarixda turibdi. Codemagic sozlangandan keyin
> Play Console → App signing → Upload key → **Request reset** orqali yangi upload
> key qo'ying va Codemagic'dagi keystore'ni yangilang. App signing key Google'da,
> shuning uchun ilova xavf ostida emas.

## App Store Connect'da bajarilgan sozlamalar (2026-11-30)

| Bo'lim | Holat |
|---|---|
| Bundle ID `uz.visionhr.mobile` | Apple Developer'da ro'yxatdan o'tdi (Team `JTKYT5PCT9`) |
| Ilova | **Vision HR**, App ID `6840971507`, iOS, en-US, SKU `visionhr-mobile-001` |
| Privacy Policy URL | `https://visionhr.uz/privacy` |
| App Privacy (data types) | Name, Precise Location, Photos or Videos, User ID — har biri App Functionality · Linked · Tracking: No. **"Publish" tugmasini egasi bosishi kerak** |
| Pricing | Free ($0.00), Base: United States |
| Availability | 175 mamlakat, "Available on App Release"; Mac va Vision Pro'da taqdim etish **o'chirilgan** (faqat iPhone) |
| Category | Business / Productivity |
| Content Rights | Uchinchi tomon kontenti yo'q |
| Age Rating | **4+** (barcha savollar No/None) |
| iOS versiya | **1.0.3**, Copyright `2026 Vision HR`, Support/Marketing URL `https://visionhr.uz` |
| Reliz usuli | **Manually release** — App Review tasdiqlagach ham "Release" tugmasini siz bosasiz |

| Listing matni | Subtitle, Promotional Text, Description, Keywords — kiritildi (2026-12-01); matn [APPSTORE_LISTING.md](APPSTORE_LISTING.md) dan |

Qolganlari (hammasi egasi tomonidan):
- **Build** — `ios-release-manual` (API kalitsiz): sertifikat + profil yuklash, pastdagi bo'lim
- App Privacy → **Publish** tugmasi
- App Review Information: demo login/parol, filial koordinatasi, aloqa ism/telefon/email
- Skrinshotlar: 6.9" iPhone, 1290×2796, haqiqiy qurilmada (ML Kit simulyatorda ishlamaydi)

## iOS: API kalitsiz yo'l (Saeed'ga bog'liq emas) — `ios-release-manual`

App Store Connect API kaliti kerak emas. Sertifikat va profilni Apple Developer
portalda **o'zingiz** yaratasiz (bundle ID'ni yarata olgan rolingiz yetadi).

### 1. Sertifikat so'rovi (CSR) — Mac'da, Xcode shart emas
1. **Keychain Access** → menyu *Keychain Access → Certificate Assistant →
   Request a Certificate From a Certificate Authority…*
2. User Email: Apple ID'ingiz; Common Name: `Vision HR Distribution`; CA Email: bo'sh;
   **Saved to disk** → Continue → `CertificateSigningRequest.certSigningRequest`

### 2. Distribution sertifikati — developer.apple.com
1. Certificates, Identifiers & Profiles → **Certificates → +**
2. **Apple Distribution** → Continue → CSR faylni yuklang → Continue → **Download**
3. Yuklangan `.cer` ni ikki marta bosing (Keychain'ga tushadi) → Keychain Access →
   *My Certificates* → `Apple Distribution: Saeed Mahmood (JTKYT5PCT9)` → o'ng tugma →
   **Export** → format `.p12`, parol qo'ying (eslab qoling)

### 3. Provisioning profile — developer.apple.com
1. **Profiles → +** → Distribution: **App Store Connect** → Continue
2. App ID: **Vision HR (uz.visionhr.mobile)** → sertifikat: hozirgina yaratilgan →
   Profile Name: `visionhr_appstore` → Generate → **Download** (`.mobileprovision`)

### 4. Codemagic'ga yuklash — codemagic.io → Settings → Code signing identities
- **iOS certificates** → `.p12` + parol → Reference name: **`visionhr_dist`**
- **iOS provisioning profiles** → `.mobileprovision` → Reference name: **`visionhr_appstore`**

Nomlar `codemagic.yaml` dagi bilan harfma-harf bir xil bo'lsin.

### Hozirgi holat (2026-12-02)
- **Android 1.0.4 (9)** yig'ildi va imzolandi (`3A:D3:A3:34…`):
  `~/Desktop/visionhr-ios-signing/VisionHR-1.0.4-build9.aab` (Play uchun) va
  `VisionHR-1.0.4-build9-TEST.apk` (qurilmada sinash uchun). Play'ga yuklash —
  qurilmada liveness tasdiqlangandan keyin.
- **iOS build #2** (1.0.4, commit `6efe21e`): https://codemagic.io/app/6b0d58488c09fdba0888de2d/build/6b0fa7f67db6af2a27666bfc
  Tugagach `.ipa` → Transporter. Transporter'ga **ASC'dagi Gmail Apple ID** bilan kiriladi
  (`xushnudxudoynazarov@gm…`), `…@abbot.uz` EMAS (u boshqa team — "No suitable application records").
- **1.0.4+9**: liveness soddalashtirildi (markaz tekshiruvi olib tashlandi, kadr yo'qolishi
  progressni o'chirmaydi, bosh burish ikki tomonga ham qabul qilinadi). Android va iOS
  shu versiyadan qayta yig'iladi.

#### Oldingi (1.0.3+8)
- Sertifikat va profil Codemagic'ga yuklangan: `visionhr_dist`, `visionhr_appstore`
- **Build #1 muvaffaqiyatli** (2026-12-02, 18m 46s): https://codemagic.io/app/6b0d58488c09fdba0888de2d/build/6b0f17707db6af2a27663446
  Artifact `hr_mobile.ipa` tekshirildi: `uz.visionhr.mobile` 1.0.3 (8), profil
  `visionhr_appstore`, imzo Apple Distribution (JTKYT5PCT9), codesign OK, arm64.
  Lokal nusxa: `~/Desktop/visionhr-ios-signing/VisionHR-1.0.3-build8.ipa`
- Keyingi qadam: **Transporter** → Apple ID bilan kirish → `.ipa` → Deliver.
  10–30 daqiqada App Store Connect → TestFlight'da ko'rinadi; so'ng versiya 1.0.3 ga
  build biriktiriladi.

### 5. Build va yuklash
- Codemagic → visionhr-mobile → *Start new build* → branch `release/codemagic-setup`
  → workflow **ios-release-manual**. ~15–25 daqiqa.
- Artifact'dan `hr_mobile.ipa` ni yuklab oling.
- **Transporter** (Mac App Store, bepul) → Apple ID bilan kiring → `.ipa` ni tashlang →
  **Deliver**. 10–30 daqiqada App Store Connect → TestFlight'da paydo bo'ladi.

## iOS: birinchi submission

Xcode o'rnatilgandan keyin:

```sh
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept
cd ios && pod install && cd ..
open ios/Runner.xcworkspace
```

Xcode → Runner target → Signing & Capabilities:
- Automatically manage signing ✅
- Team: Apple Developer hisobingiz
- Bundle Identifier: `uz.visionhr.mobile` (tegmang)

Keyin:

```sh
flutter build ipa --release
```

Natija: `build/ios/ipa/hr_mobile.ipa` → Transporter yoki Xcode Organizer orqali
App Store Connect'ga yuklanadi.

Qolgan metadata va rad etilish xavflari uchun [APPSTORE.md](APPSTORE.md) ga qarang.

## Har relizdan oldin

- [ ] `pubspec.yaml` dagi `version:` oshirilgan (Play'dagi versionCode'dan katta)
- [ ] `flutter analyze` toza
- [ ] Haqiqiy qurilmada kamera + GPS + login sinalgan (simulyatorda ML Kit ishlamaydi)
- [ ] Imzolangan AAB `visionhr.jks` bilan yig'ilgan
