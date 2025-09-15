# 🔧 Google Console Setup - Chi tiết

## 📱 Client IDs hiện tại
```
Web: 820863045757-bchip9abkhu4h8om190hmmg7sd6t6cq2.apps.googleusercontent.com
Android: 820863045757-30j9es9v30ltnk3lqera90nijpcapplp.apps.googleusercontent.com
iOS: 820863045757-uiaiscujfl7jiu61pn9nglgd45ecjlod.apps.googleusercontent.com
```

## 🚨 Lỗi hiện tại
```
PlatformException(sign_in_failed, com.google.android.gms.common.api.ApiException: 10:, null, null)
```

**Error Code 10 = DEVELOPER_ERROR**: Cấu hình Google Console chưa đúng

## 🔑 SHA-1 Fingerprints cần thêm

### **Debug Keystore SHA-1:**
```
DA:39:A3:EE:5E:6B:4B:0D:32:55:BF:EF:95:60:18:90:AF:D8:07:09
```

### **Cách lấy SHA-1 thực tế:**

#### **Windows:**
```cmd
cd %USERPROFILE%\.android
keytool -list -v -keystore debug.keystore -alias androiddebugkey -storepass android -keypass android
```

#### **Mac/Linux:**
```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

## 📋 Các bước cấu hình Google Console

### **Bước 1: Truy cập Google Cloud Console**
1. Mở [Google Cloud Console](https://console.cloud.google.com/)
2. Chọn project có ID `820863045757`
3. Vào **APIs & Services** > **Credentials**

### **Bước 2: Cập nhật Android Client**
1. Click vào Android Client ID: `820863045757-30j9es9v30ltnk3lqera90nijpcapplp.apps.googleusercontent.com`
2. Kiểm tra **Package name**: `com.pizzadolce.mb`
3. Thêm **SHA-1 certificate fingerprint**:
   ```
   DA:39:A3:EE:5E:6B:4B:0D:32:55:BF:EF:95:60:18:90:AF:D8:07:09
   ```
4. Click **Save**

### **Bước 3: Kiểm tra Web Client**
1. Click vào Web Client ID: `820863045757-bchip9abkhu4h8om190hmmg7sd6t6cq2.apps.googleusercontent.com`
2. Thêm **Authorized JavaScript origins**:
   ```
   http://localhost:3000
   http://10.0.2.2:3000
   ```
3. Thêm **Authorized redirect URIs**:
   ```
   http://localhost:3000/auth/google/callback
   http://10.0.2.2:3000/auth/google/callback
   ```
4. Click **Save**

### **Bước 4: Enable APIs**
1. Vào **APIs & Services** > **Library**
2. Tìm và enable các APIs sau:
   - **Google Sign-In API**
   - **Google+ API** (nếu có)
   - **People API**

### **Bước 5: OAuth Consent Screen**
1. Vào **APIs & Services** > **OAuth consent screen**
2. Chọn **External** user type
3. Điền thông tin:
   - **App name**: Pizza Dolce Mobile
   - **User support email**: your-email@domain.com
   - **Developer contact information**: your-email@domain.com
4. Thêm **Scopes**:
   - `../auth/userinfo.email`
   - `../auth/userinfo.profile`
5. Thêm **Test users** (nếu app chưa publish):
   - Email accounts bạn muốn test

## 🔍 Troubleshooting

### **Error Code 10 (DEVELOPER_ERROR)**
- ✅ Package name phải khớp: `com.pizzadolce.mb`
- ✅ SHA-1 fingerprint phải chính xác
- ✅ Google Sign-In API phải enabled
- ✅ OAuth consent screen phải configured

### **Error Code 12 (SIGN_IN_CANCELLED)**
- User cancelled sign-in process
- Normal behavior, không phải lỗi

### **Error Code 7 (NETWORK_ERROR)**
- Kiểm tra internet connection
- Kiểm tra firewall/proxy

## 📱 Test trên Device

### **Emulator:**
- Sử dụng Google Play Services emulator image
- Đăng nhập Google account trên emulator

### **Physical Device:**
- Cài đặt Google Play Services
- Đăng nhập Google account
- Enable "Unknown sources" nếu cần

## 🔄 Sau khi cấu hình

### **1. Clean & Rebuild:**
```bash
flutter clean
flutter pub get
flutter build apk --debug
```

### **2. Test Sign-In:**
1. Mở app
2. Tap "Đăng nhập với Google"
3. Chọn account
4. Kiểm tra console logs để debug

### **3. Console Logs để kiểm tra:**
```
=== Google Sign-In Debug ===
Android Client ID: 820863045757-30j9es9v30ltnk3lqera90nijpcapplp.apps.googleusercontent.com
Web Client ID: 820863045757-bchip9abkhu4h8om190hmmg7sd6t6cq2.apps.googleusercontent.com
GoogleSignIn instance created
Sign-in result: GoogleSignInAccount{displayName: ..., email: ...}
Authentication: ID Token available
Calling backend with ID Token
```

## ✅ Checklist

- [ ] Google Cloud Console project selected
- [ ] Android Client ID configured với đúng package name
- [ ] SHA-1 fingerprint added (debug keystore)
- [ ] Web Client ID configured với redirect URIs
- [ ] Google Sign-In API enabled
- [ ] OAuth consent screen configured
- [ ] Test users added (nếu cần)
- [ ] App cleaned & rebuilt
- [ ] Test trên device/emulator 