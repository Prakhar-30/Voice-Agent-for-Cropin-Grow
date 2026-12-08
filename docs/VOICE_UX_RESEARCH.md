# Voice UX research for the Grow assistant

These are the findings behind the assistant's flow, entry points, greetings and messages. Each rule names the place in the code that follows it.

## 1. Who is talking, and where

Grow is used in the field by agronomists, field officers and farmers. They work outdoors with variable network and their hands are often busy, and many are more fluent speaking than reading English. Research on voice systems for farmers points the same way:

- **FarmChat** (University of Washington) found that low-literacy farmers did better with voice *plus* a screen than with either alone. They want to see what was heard and what will happen. [FarmChat paper](https://ubicomplab.cs.washington.edu/pdfs/farmchat.pdf), [project page](https://ubicomplab.cs.washington.edu/publications/farmchat)
- **Farmer.Chat** (Digital Green) found that local-language support, short answers and fast responses decide whether people keep using it. [arXiv 2409.08916](https://arxiv.org/html/2409.08916v2)
- **Avaaj Otalo** (a voice forum for small farmers in Gujarat) found that open speech, not menus, is what drives use. Recognition errors must be recoverable without starting again. [paper](https://collablab.northwestern.edu/CollabolabDistro/nucmc/PatelEtAl-AvaajOtalo-VoiceForumForSmallFarmers-2010.pdf)
- More recent work on agricultural voice assistants confirms the same priorities: latency and code-mixed speech (Hinglish). [arXiv 2601.11537](https://arxiv.org/pdf/2601.11537v1)
- A position paper on voice interfaces for low-literacy users stresses never leaving the user at a dead end. [EPFL](https://infoscience.epfl.ch/record/173172/files/SIMPE_WS_positionPaperKnoche_camera-ready.pdf?version=1)

**Applied:**
- The assistant is a panel docked over the real screen, never a separate chat app. Every command visibly drives the screen the user already knows (`lib/voice/ui/voice_panel.dart`, `AppState` shared by UI and agent).
- The live transcript and the assistant's reply are always shown, not only spoken.
- A keyboard fallback is one tap away.
- Hinglish is understood out of the box (`lib/voice/language/hinglish.dart`).

## 2. Entry points

Guidance from [Justinmind](https://www.justinmind.com/ui-design/voice-user-interface), [Fuselab](https://fuselabcreative.com/voice-user-interface-design-guide-2026/), [thedan.design](https://thedan.design/insights/voice-ui-design-in-2026-best-practices-prototyping-and-the-future-of-conversational-ux/) and [Appinventiv](https://appinventiv.com/blog/voice-user-interface-design/):
- Voice should be discoverable in a consistent place.
- It should never be forced, and it should not take over the layout.

**Applied, without changing any Grow layout:**

| Entry point | Where | Why |
|---|---|---|
| Mic in the app bar | Every tab, next to QR and bell; right side of every pushed screen | One consistent spot, like search |
| Assistant panel | Slides up over the current screen, styled like Grow's bottom sheets | The screen stays visible, so commands are seen working |
| Suggestion chips | Up to 3 per screen, from `Prompts.examplesFor(route)` | Teaches what can be said without a help page |
| Help (?) and keyboard | Panel footer | Recovery, and quiet places |

## 3. Greetings and turn length

**Rules:**
- Keep each turn to one breath.
- Give at most three examples.
- Greet by time of day.
- Don't repeat the full intro on later opens.
- Speak and show at the same time.

([Unified Infotech](https://www.unifiedinfotech.net/blog/the-ultimate-voice-user-interface-vui-guide-for-mobile-app-development/), [Studio Ubique](https://www.studioubique.com/voice-user-interfaces/), [think.design](https://think.design/blog/a-developers-guide-to-voice-user-interface-design/))

**Applied (`lib/voice/agent/prompts.dart`):**
- **First open:** "Good afternoon! Hi, I'm your Grow assistant. I can find farmers and plots, fill forms for you, raise alerts and answer questions about your farms." Three examples for the current screen follow.
- **Later opens:** "How can I help?"
- **On a form:** "Tell me the farmer details in any order. I'll fill them in and tell you what's left."

## 4. Confirmations and corrections

**Findings:**
- Use *implicit* confirmation for low-risk reads ("Opening Assets…") and *explicit* confirmation before anything that saves ([Consagous](https://www.consagous.co/blog/creating-outstanding-ux-ui-for-voice-user-interfaces)).
- Users correct themselves mid-sentence with cues like "actually", "no, change …" or "sorry". The system should take the new value and say what it replaced ([Corrections in conversational IVR](https://medium.com/cxinnovations/corrections-in-conversational-ivr-part-1-5fb0d2e2caf5)).
- Voice form-filling patents describe the same pattern: fill what was heard, flag low-confidence values, prompt only for what is missing, and allow filling in any order. Examples: [US 7,124,085](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/7124085), [US 9,165,554](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/9165554), [US 10,229,682](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/10229682), [EP 2 282 308](https://data.epo.org/publication-server/rest/v1.2/patents/EP2282308NWA1/document.pdf).

**Applied (`lib/voice/form_fill/`):**
- **After each utterance, the review card shows:**
  - **Filled:** a green check on the field.
  - **Please check:** an orange outline on the field, plus the reason ("I heard 9 digits; a mobile number has 10").
  - **Still left:** required fields still missing.
- **Repeats are handled by `FormMerger`:**
  - The same value again confirms a doubtful field.
  - A correction cue overwrites.
  - A value the user typed by hand is never overwritten silently.
  - A different value with no cue is taken as doubtful, and the agent says what it replaced.
- **Save always asks first:** "All required details are filled. Shall I submit?"
- **Photos are never faked.** The agent says photos must be taken on the screen and points to the Take Photos tile.

## 5. Not understood, and other languages

**Rule:** don't loop on "Sorry?". After two misses, change strategy.

**Applied:**
- **First miss:** a short re-prompt with examples.
- **Second miss with poor audio:** offer another language.
- **Speech in a script the app has no pack for:** offer that pack straight away ("It sounds like you're speaking Hindi. Download the Hindi pack to continue?").
- Packs download on demand, so the base app stays small (`docs/ARCHITECTURE.md` §4).

## 6. Listening without cutting people off

Platform recognisers stop after short silences, so people pausing to think ("ummm…", looking at a document) get cut off. The listener:
- keeps the turn open across recogniser restarts;
- stretches the allowed silence after fillers and dangling words ("and", "the");
- ends the turn only on a real pause (`docs/ARCHITECTURE.md` §5).

A light haptic tick marks when listening starts, and the user can always tap the mic to interrupt.
