# Web platform folder

Flutter Web کے standard files GitHub Actions میں `flutter create . --platforms=android,web` سے generate ہوں گے۔
Web output `build/web/` میں تیار ہوگا اور workflow artifact کے طور پر دستیاب ہوگا۔

مقامی Web Build سے پہلے `bash scripts/fetch_web_segmentation_runtime.sh` چلائیں۔ اس سے مقررہ MediaPipe runtime بنڈل میں شامل ہوتا ہے۔ براؤزر تصویر کو اسی ڈیوائس پر پروسیس کرتا ہے۔
