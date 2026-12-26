# MediScan AI - Google ML Kit OCR Release Rules
#
# The current OCR implementation uses Latin recognition only.
# The following optional script modules are intentionally absent.
# Review these rules before enabling additional OCR scripts.

-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**