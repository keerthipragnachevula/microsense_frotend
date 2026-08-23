# Android permissions — merge into your generated manifest

After you run `flutter create .` (see README step 2), Flutter generates
`android/app/src/main/AndroidManifest.xml`. Open it and add these two lines
**inside the `<manifest>` tag, above `<application>`**:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
```

Without `INTERNET`, every API call to the backend fails silently on a real
device (works fine on some emulators, which is what makes this easy to
miss). Without `CAMERA`, the barcode/OCR scan screens won't be able to open
the camera and will throw a permission error at runtime.

If you also want gallery picking (`image_picker` → `ImageSource.gallery`)
to work on very old Android versions, you may need:

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
```

This isn't required on modern Android (API 33+), which uses the
system photo picker instead.
