# 🔐 Google Sign-In Configuration Guide

## 📱 Vấn đề hiện tại
Mobile app đang gặp lỗi Google Sign-In:
```
Lỗi Google Sign-In: Không lấy được Google id Token (thiếu serverClientId hoặc Play services)
```

## 🛠️ Các bước cấu hình cần thiết

### **1. Tạo Google Cloud Project**

1. Truy cập [Google Cloud Console](https://console.cloud.google.com/)
2. Tạo project mới hoặc chọn project hiện có
3. Enable Google Sign-In API

### **2. Cấu hình OAuth 2.0 Client IDs**

#### **Web Client ID (Server verification)**
- Type: Web application
- Authorized JavaScript origins: `http://localhost:3000` (dev), `https://yourdomain.com` (prod)
- Authorized redirect URIs: `http://localhost:3000/auth/google/callback` (dev)

#### **Android Client ID (Mobile app)**
- Type: Android
- Package name: `com.pizzadolce.mb`
- SHA-1 certificate fingerprint: Lấy từ keystore

#### **iOS Client ID (iOS app)**
- Type: iOS
- Bundle ID: `com.pizzadolce.mb`

### **3. Lấy SHA-1 Certificate Fingerprint**

#### **Debug keystore:**
```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

#### **Release keystore:**
```bash
keytool -list -v -keystore your-release-key.keystore -alias your-key-alias
```

### **4. Cập nhật app_config.dart**

Thay thế các placeholder values bằng Client IDs thực tế:

```dart
class AppConfig {
  // Google Sign-In Configuration
  static const String googleWebClientId = 'YOUR_WEB_CLIENT_ID.apps.googleusercontent.com';
  static const String googleAndroidClientId = 'YOUR_ANDROID_CLIENT_ID.apps.googleusercontent.com';
  static const String googleIosClientId = 'YOUR_IOS_CLIENT_ID.apps.googleusercontent.com';
}
```

### **5. Cập nhật google-services.json**

1. Tải file `google-services.json` từ Google Cloud Console
2. Đặt vào `android/app/google-services.json`
3. Đảm bảo package name khớp với `com.pizzadolce.mb`

### **6. Cập nhật build.gradle**

#### **Project-level (`android/build.gradle.kts`):**
```kotlin
buildscript {
    dependencies {
        classpath("com.google.gms:google-services:4.4.0")
    }
}
```

#### **App-level (`android/app/build.gradle.kts`):**
```kotlin
plugins {
    id("com.google.gms.google-services")
}

android {
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
```

## 🔍 Kiểm tra cấu hình

### **1. Verify Google Services Plugin**
```bash
flutter clean
flutter pub get
cd android
./gradlew clean
cd ..
flutter build apk --debug
```

### **2. Test Google Sign-In**
1. Chạy app trên device/emulator
2. Tap "Đăng nhập với Google"
3. Chọn Google account
4. Kiểm tra không có lỗi

## 🚨 Troubleshooting

### **Lỗi thường gặp:**

#### **"Không lấy được Google idToken"**
- ✅ Kiểm tra `google-services.json` đã đúng vị trí
- ✅ Kiểm tra package name khớp với Google Cloud Console
- ✅ Kiểm tra SHA-1 fingerprint đúng
- ✅ Kiểm tra Google Sign-In API đã enable

#### **"Play services not available"**
- ✅ Cài đặt Google Play Services trên device/emulator
- ✅ Sử dụng Google Play Services emulator image

#### **Build errors**
- ✅ Java 17 đã cài đặt
- ✅ Gradle version tương thích
- ✅ Clean và rebuild project

## 📋 Checklist

- [ ] Google Cloud Project created
- [ ] Google Sign-In API enabled
- [ ] OAuth 2.0 Client IDs configured
- [ ] SHA-1 fingerprint added
- [ ] `google-services.json` downloaded
- [ ] `app_config.dart` updated with real Client IDs
- [ ] Build.gradle files updated
- [ ] App builds successfully
- [ ] Google Sign-In works on device

## 🔗 Useful Links

- [Google Cloud Console](https://console.cloud.google.com/)
- [Google Sign-In Android Setup](https://developers.google.com/identity/sign-in/android/start)
- [Flutter Google Sign-In Plugin](https://pub.dev/packages/google_sign_in)
- [Google Services Gradle Plugin](https://developers.google.com/android/guides/google-services-plugin) 