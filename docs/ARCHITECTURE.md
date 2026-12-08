# Grow voice agent – architecture

## 1. Shape

```
 mic ─► ContinuousListener ─► transcript ─► LanguagePackManager.toEnglish ─► IntentParser ─► VoiceAgent ─► AppState
        (never cuts off)                     (pack / Hinglish)               (offline rules)  (dialogue)   (same code
                                                                                                             paths as taps)
                                         FieldExtractor + FormMerger ◄── form screens register a ScreenHandle
 speaker ◄── reply text (Prompts / pack prompts) ◄──────────────────────────────┘
```

- **`AppState`** (`lib/app/app_state.dart`) is the single source of truth.
  - Taps and voice call the same methods: `openAsset`, `setAssetQuery`, `openRaiseAlert`, …
  - Each screen registers a `ScreenHandle` with its route, form session, asset and submit/save actions. The agent always knows what is on screen and acts on it.
- **`VoiceAgent`** (`lib/voice/agent/voice_agent.dart`) is the dialogue manager. It keeps one pending question at a time: yes/no, a numbered choice, a language offer, or a free-form answer such as a date.
- **NLU is rule-based and offline** (`lib/voice/nlu/`):
  - normalising number words, dates and fillers;
  - fuzzy matching against assets, farmers, projects and alert types;
  - an intent grammar per screen.

  It works with no network and answers in milliseconds. `IntentParser` returns an `Intent(type, slots)` contract, so an LLM or a server-side NLU can replace it later without touching the agent.
- **UI widgets have no voice logic.** `SessionField` only renders `FieldState` (`filled` / `doubtful` / `empty`, and its source), which the agent writes.

## 2. Conversation flows

| Say | What happens |
|---|---|
| "open the assets page and search for begur plot 4" | Switches to the Assets tab and types the query. One clear match: "Found begur plot 4/CA-1… Shall I open it?" Several: numbered choices ("the second one" works) |
| "add farmer Suresh Patil phone 98450 12345 village Begur" | Opens Add Farmer and fills it. Replies with filled, please-check (Farmer Name, since it was heard before any label) and still-left (Project, Address) |
| "change mobile to 98450 54321" / "actually the village is Hosur" | Correction cue: overwrites and says what it replaced |
| "what's left" / "read back" / "clear the village" | Review, read-back, clear a field |
| "submit" | Explicit confirmation, then the screen's own submit |
| "raise alert brocli alert" (on a plot) | Select alert type, then Raise Alert. The rest by voice: "affected area 2 acres harvest loss 10 percent comment leaves turning yellow" |
| "raise an alert" (no type) | Asks for the plot (any plot name, or a number), then reads the alert types as numbered choices ("the last one", "number 2", or the name). Reads the description, symptoms and advice, then asks each field in turn: affected area, harvest loss, comments ("skip" to leave out), photos, save |
| "what are my tasks today" / "list out all the tasks" / "what about tomorrow" | Scheduled tasks (overdue, today, upcoming) and unscheduled tasks, on the Tasks page and spoken |
| "scheduled tasks on begur plot 4" / "unscheduled tasks on begur plot 4" | That plot's crop-calendar tasks with due dates, or its ad-hoc task forms |
| "sort by name z to a" / "filter broccoli" / "clear filters" | Sort sheet and Asset Filter |
| "fill task for 10to20 and asset 1" → "next" | Fill Task selection, then "No Common Task" or the task list |
| "how many farmers", "who owns begur plot 4", "sowing date of begur plot 4" | Answers from the repository. A missing sowing date offers to record it ("12 March") |
| "crop health of begur plot 4", "weather", "expected yield" | Farm intelligence (§6) |
| "open regional bulletins / boletín climático" | Reports tab and folder |

## 3. Form filling

- **`FieldExtractor`** pulls everything it can from one utterance:
  - Field labels are found anywhere ("mobile", "pin code", "harvest loss"). Weak labels ("name", "comment", "phone") count only at phrase boundaries.
  - Each value is parsed by type: phone, number, area plus unit, date, select (fuzzy against the options), text.
  - Unlabelled values are detected from their shape: a 10-digit number is the mobile, "2 acres" is an area, "10 percent" is harvest loss.
  - A short name said before any label ("Suresh Patil phone …") becomes the record's name, marked *doubtful*.
- **`FormMerger`** applies the repeat rules:
  - empty field → filled (doubtful if confidence < 0.75);
  - same value again → confirms a doubtful field;
  - correction cue → overwrite;
  - typed value → kept;
  - otherwise → doubtful, and the agent asks.
- **`FormSession`** lists missing-required, doubtful and filled fields. The agent's reply is built from those lists, and the `FillReviewCard` shows them.

## 4. Language packs

- **Only English ships in the app.** The other packs are downloaded on demand:
  - **Indian:** Hindi, Tamil, Telugu, Kannada, Malayalam, Punjabi, Bengali, Gujarati.
  - **International:** Spanish, French, German.
- **Detection:** `Languages.detectForeign` looks at the Unicode script, or at romanised giveaway words.
  - When speech is in another language, the agent offers that pack at once.
  - After two misunderstood turns with poor audio, it offers the language picker.
- **A pack** is `language_packs/<code>.json`, generated by `tool/gen_packs.py`. It holds:
  - a **lexicon** of local words to English NLU tokens, with Indic digits converted to ASCII;
  - translated **prompts** and **labels**;
  - `verbFinal`: SOV languages move the command verb to the front, clause by clause;
  - `asrModel`: optional on-device streaming model metadata.
- **Download:** only English ships in the app. The other packs are hosted on GitHub, in this repository's `language_packs/` folder, and `HttpPackDownloader` fetches them from `https://raw.githubusercontent.com/Prakhar-30/Voice-Agent-for-Cropin-Grow/HEAD/language_packs/<code>.json`. Set `--dart-define=LANG_PACK_BASE_URL=…` to host them elsewhere.
  - `PackStore` saves each downloaded pack on the phone and restores it at start, so a language keeps working offline after a restart.
  - Speech models come from the sherpa-onnx GitHub releases.
- **Hinglish** (`lib/voice/language/hinglish.dart`) is a small table bundled with English:
  - Romanised Hindi mixed with English is understood without any download: "assets page kholo aur begur plot 4 search karo", "naya kisan add karo", "farmer ka naam Ramesh hai".
  - The Hindi pack merges the same table, and also maps English words as a Hindi recogniser spells them (फार्मर, एसेट, ऐड करो).
  - English recognition runs as `en_IN`, with Hinglish phrase hints.

## 5. Listening that doesn't cut people off

- **Hold to talk.** The floating mic opens the panel. The panel's mic records only while it is held, and the turn is exactly what was said while holding; letting go sends it. Pauses while holding never end the turn. The assistant never starts listening by itself, so it cannot hear its own spoken reply.
- **Forms, one question at a time.** After each answer the agent asks for the next required field ("What is the mobile number?"). A bare answer goes into the field just asked, unless it clearly matches another dropdown's option.

The endpointing below is still used whenever a turn is not held (and by the on-device tests):

- **`ContinuousListener`** (`lib/voice/speech/continuous_listener.dart`) sits on top of the platform recogniser. When the recogniser stops on its own, the listener restarts it and stitches the segments into one turn.
- **`TurnEndpointer`** decides when the person has actually finished:

  | Situation | Silence allowed |
  |---|---|
  | Base | 2.2 s |
  | After a hesitation filler ("umm", "uhh", "matlab") | 4.5 s |
  | After a dangling word ("and", "the", "is") | 4 s |
  | Before the first word | 8 s |

  - Any voice energy (sound level ≥ 0.25) resets the clock.
  - The maximum turn is 90 s.
  - Fillers are removed before parsing.
- **Pluggable engine:** `SpeechEngine` is an interface. The device engine uses `speech_to_text` in dictation mode, with contextual phrases (asset, farmer, project and alert-type names, form labels, Hinglish hints).
- **On-device engine** (`lib/voice/speech/`): offline, streaming, never stops on its own.
  - `OnDeviceSpeechEngine` records 16 kHz mono PCM with `record` and feeds it to a sherpa-onnx streaming zipformer (`StreamingDecoder`).
  - sherpa-onnx's own endpointing is off. Only `TurnEndpointer` decides when a turn ends, so pauses and fillers follow the rules above.
  - When the turn ends, the decoder pads 2 s of silence so the last word is not clipped.
  - `HybridSpeechEngine` uses the on-device engine when that language's model is installed, and the phone's recogniser otherwise.
- **Models** (`AsrModels`, downloaded with the language pack or from the English row of the language picker; `ASR_MODEL_BASE_URL` overrides the mirror):

  | Language | Model | Size |
  |---|---|---|
  | English, French, German | Kroko streaming zipformer | 55 MB each |
  | Spanish | Kroko streaming zipformer | 119 MB |
  | Bengali | Vosk streaming zipformer | 84 MB |
  | Hindi, Tamil, Telugu, Kannada, Malayalam, Punjabi, Gujarati | no open streaming model yet: uses the phone's recogniser | – |

  - `AsrModelStore` downloads the `.tar.bz2`, unpacks it in an isolate under the app-support folder, and checks for the four model files.
  - If the model download fails, the language pack is still installed.
- **Tested with the real model:** `test/asr/` synthesises speech with an offline TTS, plays it in real time with real pauses, and checks what the listener hears:
  - "Open the assets page and … (3.5 s) … search for bay gore plot four" arrives as one turn.
  - A 3 s pause while reading out a mobile number does not split the turn.
  - A complete sentence followed by silence does end the turn.

  These tests are skipped unless the model folders are provided (see README).

## 6. Farm intelligence: data needed from the APIs

`IntelligenceService.forAsset(asset)` returns `PlotIntelligence`. The mock (`MockIntelligenceService`) returns what the screenshots show. Replace it with the Cropin Intelligence client. Fields:

| Field | Card / question | Note |
|---|---|---|
| `temperatureC`, `condition`, `locationLabel`, `observedAt` | Weather card, "weather" | |
| `humidityPct`, `rainfallNext7DaysMm` | "will it rain", weather advisory | |
| `ndvi`, `cropHealthStatus`, `cropHealthTrend` | Crop Health, "crop health of …" | `null` → "No data available": needs an audited boundary and crop age |
| `expectedYieldKgPerAcre`, `growthStage` | Yield & Growth | `null` → `NO_DATA_FOUND`, as in the app |
| `weatherAdvisory` | Weather & Climate Advisory | |

## 7. Files

- **App and screens:**
  - `lib/app/`: state, navigation, `AppScope`.
  - `lib/screens/`: Grow screens, laid out to match the reference screenshots.
  - `lib/widgets/`: shared Grow widgets.
- **Voice:**
  - `lib/voice/agent/`: dialogue manager and prompts.
  - `lib/voice/nlu/`: intents, normaliser, dates, fuzzy matching.
  - `lib/voice/form_fill/`: extractor and merger.
  - `lib/voice/speech/`: engines (platform, on-device, hybrid), model store, continuous listener, endpointer.
  - `lib/voice/language/`: languages, packs, Hinglish.
  - `lib/voice/ui/`: assistant panel, review card, language picker.
- **Tools:**
  - `tool/preview_main.dart`: dev entry for screenshot checks (`/?cmd=open assets|sort`).
  - `tool/gen_packs.py`: regenerates `language_packs/`.
