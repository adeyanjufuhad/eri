# Release shrinking (R8). ML Kit's text recognizer refers to the Chinese, Devanagari, Japanese and Korean models,
# which Eri doesn't ship (receipts are Latin script). Tell R8 they're missing on purpose.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
