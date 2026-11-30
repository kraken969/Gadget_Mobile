# R8 rules for release builds (see build.gradle.kts).
# Flutter, Firebase and share_plus ship their own keep rules; these lines only
# silence warnings about optional classes that release builds don't include.

# Flutter's deferred-components support references Play Core, which this app
# doesn't use.
-dontwarn com.google.android.play.core.**
