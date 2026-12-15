# Activity 5: SmartCrop (offline plant disease classification)
Alyana Bulosan

## Setup
1. Put the Kaggle model in `assets/model.tflite` (labels are in `assets/labels.txt`).
2. In this folder run: `flutter create --platforms=android --project-name smartcrop .`
3. In `android/app/build.gradle.kts` set `minSdk = 26`.
4. `flutter pub get`
5. `flutter run` with an Android phone connected.

If predictions look random, change `kInputScale` in `lib/classifier.dart`.
