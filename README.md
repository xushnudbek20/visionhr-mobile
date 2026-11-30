# Vision HR mobile

Xodimlar uchun Flutter ilovasi: login, bugungi davomat, GPS orqali filialni tekshirish va yuzni kamera bilan tasdiqlash.

## Ishga tushirish

```sh
flutter pub get
flutter run
```

`flutter analyze` va `flutter test` bilan kodni tekshirish mumkin. Kamera va GPS oqimini haqiqiy Android yoki iPhone qurilmasida sinash kerak.

## Android release imzolash

Release kaliti va parollarni repozitoriyga qo‘shmang. Imzolangan APK/AAB yig‘ishdan oldin quyidagi muhit o‘zgaruvchilarini o‘rnating:

```sh
export VISIONHR_KEYSTORE_PATH=/absolute/path/to/visionhr.jks
export VISIONHR_KEY_ALIAS=visionhr
export VISIONHR_KEY_PASSWORD=...
export VISIONHR_STORE_PASSWORD=...
flutter build appbundle --release
```

Oldingi kodda imzolash paroli ochiq yozilgan edi. Agar o‘sha kalit haqiqiy release kaliti bo‘lsa, yangi kalitga o‘tish rejasini tayyorlang.

## API

Ilova `https://api.visionhr.uz/api/v1` ga ulanadi. Token qurilmaning xavfsiz saqlash joyida turadi. Davomat yuborilganda `multipart/form-data` so‘roviga `type`, `location_id`, `photo` nomli JPEG fayli va ixtiyoriy `comment` maydoni qo‘shiladi.
