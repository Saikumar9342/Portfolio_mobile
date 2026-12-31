# Atom native Studio integration — review candidate
Source: Portfolio_mobile / Atom Portfolio Android app (not Resume-Agent web).
The existing customer's published portfolio settings (theme, hero image, section order) are a product feature, not native app appearance. They stay intact; label is clarified.
Atom native component variants are consumed from Studio's published UI v1 fixed HTTPS endpoint. Existing base ThemeData is an offline fallback only for the mapped families. Strict parser accepts the current shared published contract and ignores foreign Orbis-only overrides; no arbitrary CSS, URLs or executable code are evaluated.
Mapped: input style, primary button style, generic card style, corner radius, generic card/form density. Remaining: native per-screen hardcoded colors, typography, app icon, navigation, motion, individual layout and other elements. Do not claim full coverage.
Current HTTP load is compile-gated, and Studio native preview remains disconnected pending an authenticated native renderer bridge and exact apply acknowledgment. This is not a Flutter web preview.
Production Orbis and Studio are untouched; preserve auth, Firestore settings and flows. Validate in native Flutter tests and an Android emulator/device before publishing or enabling.

Follow-up candidate: read-only Studio brand v1 for Atom display name, accessible primary/accent colors on shared native components, and reduced route transitions. Existing installed app icon and heading asset unchanged until native verification. No app user data or settings are written by the brand adapter.
