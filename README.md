# Cropin Grow – Voice Agent (Flutter)

A voice assistant for the Cropin Grow field app. The Grow screens are rebuilt from the app screenshots: same layout, icons and colours. The assistant is added *on top* of them: a mic in the app bar and a panel that slides over the current screen. It drives the same screens a user would tap.

## What it does

- **Asks and acts.**
  - "Open the assets page and search for begur plot 4", then "yes" opens it.
  - "How many farmers do I have?", "Who owns begur plot 4?", "Sort by name", "Filter broccoli".
- **Fills forms from natural speech** (Add Farmer, Add Asset, Raise Alert):
  - Say the details in any order, in one go.
  - The agent reports what it **filled**, what it **isn't sure about** (orange outline on the field, with the reason) and what is **still left**.
  - Repeats confirm a doubtful value. "Change …" or "actually …" overwrites. Values typed on screen are kept.
  - Submitting always asks first.
- **Farm intelligence:** crop health, yield and growth, weather and advisory for a plot. Where there is no data, it says so the way the app does.
- **Languages without bloat:**
  - Only English is bundled. Hinglish ("naya kisan add karo") works out of the box.
  - Speaking another language offers a download: Hindi, Tamil, Telugu, Kannada, Malayalam, Punjabi, Bengali, Gujarati, Spanish, French, German. Then the conversation continues.
- **Doesn't cut you off:**
  - Listening survives recogniser restarts.
  - It waits longer after "umm…", "and…" or a pause to look at a document.
  - It ends the turn only on a real stop.

Design and research: [docs/VOICE_UX_RESEARCH.md](docs/VOICE_UX_RESEARCH.md). Internals, flows and the intelligence API fields: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Run

```bash
flutter pub get
flutter run                 # Android / iOS (microphone + speech permissions are declared)
flutter test                # NLU, form filling, listening, language packs, Hinglish, end-to-end flows
```

Screenshot preview in a browser. Commands run in order, and the panel is hidden afterwards:

```bash
flutter build web -t tool/preview_main.dart --no-web-resources-cdn
# serve build/web and open  /?cmd=open begur plot 4|show alerts
```

Only English ships inside the app. The other language packs are hosted on GitHub (`language_packs/` in this repo, served from raw.githubusercontent.com) and downloaded when the user picks a language. They are saved on the phone after that. To host them elsewhere, build with `--dart-define=LANG_PACK_BASE_URL=https://…`. To regenerate the packs: `python3 tool/gen_packs.py language_packs`.

Offline speech: with a model installed, recognition runs on the phone (sherpa-onnx), with no network and no recogniser time-outs. Models exist for English, French, German, Spanish and Bengali. The other Indian languages use the phone's recogniser.

Release APK (arm64):

```bash
flutter build apk --release --target-platform android-arm64
```

Real-model listening tests (Linux; skipped unless the folders are given):

```bash
L=~/.pub-cache/hosted/pub.dev/sherpa_onnx_linux-2.0.3/linux/x64
LD_LIBRARY_PATH=$L SHERPA_ONNX_LIB_DIR=$L \
ASR_TEST_MODEL_DIR=<sherpa-onnx-streaming-zipformer-en-kroko-2025-08-06> \
TTS_TEST_MODEL_DIR=<vits-ljs> flutter test test/asr
```

## Notes

- Icons are Material outlined stand-ins mapped in one file, `lib/theme/grow_icons.dart`. Swap in Cropin's SVGs there.
- Data and intelligence come from mocks seeded with the screenshot values: `lib/data/grow_repository.dart` and `lib/data/intelligence_service.dart`. Replace them with the real APIs.
- No screenshot was provided for the Home tab, so its layout is inferred: summary tiles, plus the Farm Intelligence block as it appears on the asset screen.
