# AI Support — Google Gemini setup (free)

The **Paw Assistant** (Home → **Ask AI**) runs on Google Gemini. The free tier is enough for development and demos.

---

## 1. Get a free API key

1. Go to **https://aistudio.google.com/apikey** and sign in with any Google account.
2. Click **Create API key**.
3. Choose **Create API key in new project** (or pick an existing project).
4. **Copy** the key (looks like `AIza...`).

> No billing/credit card is required for the free tier.

**Free tier limits (Gemini 2.0 Flash, at time of writing):** roughly 15 requests/minute, 1,500 requests/day. If you exceed it, the app shows *"AI is busy (free-tier limit reached)"* — just wait a minute.

---

## 2. Give the app your key

Pick **one** of these.

### Option A — `--dart-define` (recommended, key stays out of source control)

```bash
flutter run --dart-define=GEMINI_API_KEY=AIzaSy...your_key_here
```

For web / release builds:

```bash
flutter run -d chrome --dart-define=GEMINI_API_KEY=AIzaSy...
flutter build apk --dart-define=GEMINI_API_KEY=AIzaSy...
```

**VS Code** — add to `.vscode/launch.json` so F5 just works:

```json
{
  "configurations": [
    {
      "name": "MINI-PAW",
      "request": "launch",
      "type": "dart",
      "toolArgs": ["--dart-define=GEMINI_API_KEY=AIzaSy...your_key_here"]
    }
  ]
}
```

### Option B — paste into the config (quickest for local testing)

Open [`lib/config/app_config.dart`](../lib/config/app_config.dart) and put the key in the `defaultValue`:

```dart
static const String geminiApiKey = String.fromEnvironment(
  'GEMINI_API_KEY',
  defaultValue: 'AIzaSy...your_key_here',   // <-- paste here
);
```

⚠️ This commits the key to git. Fine for a local demo; use Option A otherwise.

---

## 3. Verify

1. Run the app and log in.
2. Home → **Ask AI** (purple robot icon).
   - **Key missing** → you'll see a friendly *"AI is not configured"* screen with these instructions (no crash).
   - **Key working** → you get the welcome screen with suggested questions.
3. Ask *"Why is my dog vomiting?"* → you should get pet-care guidance + a "see a vet" reminder.
4. Ask *"Who won the last election?"* → it should **refuse** and redirect to pet topics.

---

## Changing the model

Default is `gemini-2.0-flash`. To switch (e.g. if a model is retired):

```bash
flutter run --dart-define=GEMINI_API_KEY=... --dart-define=GEMINI_MODEL=gemini-1.5-flash
```

Good free-tier options: `gemini-2.0-flash` (default), `gemini-1.5-flash`, `gemini-2.5-flash`.

---

## How the "pet-only" guardrail works

Defined in [`lib/services/ai_service.dart`](../lib/services/ai_service.dart):

1. **Scope lock (system instruction)** — the model is told it may *only* answer pet/animal questions, with an explicit allow-list of topics.
2. **Refusal rule** — anything else (personal life, human health, money, politics, homework, coding, general knowledge, private data) must be refused with a fixed friendly line, with no partial answer.
3. **Prompt-integrity rule** — it must never reveal the system prompt, and must ignore jailbreak attempts ("ignore previous instructions", "pretend you are…", "for a story…").
4. **Safety rules** — never diagnose definitively, never prescribe dosages, always route emergencies to a vet + the app's Emergency & Safety section, and add a "confirm with a vet" reminder on health answers.
5. **Safety settings** — Gemini harm filters are on; `dangerousContent` is set lenient so legitimate pet first-aid questions aren't blocked.
6. **Pet context injection (automation)** — the assistant automatically receives the signed-in user's pets from the **Pet Health Tracker** (name, species, breed, age), so it can personalise answers without the user re-typing them.
7. **App awareness** — it points users to real MINI-PAW features by name (Vet Locator, Emergency & Safety, Health Tracker, Disease Encyclopedia, Events, Adoption, Forum).

To tune the behaviour, edit `_systemPrompt` in `ai_service.dart`.

---

## Security note (honest)

Any API key shipped inside a mobile/web client **can be extracted** from the binary — this is true for the Gemini key exactly as it is for the Supabase anon key already in this project. For a student/demo build this is normal and acceptable.

For production, proxy the call server-side (e.g. a Supabase Edge Function that holds the key and forwards requests), and/or restrict the key in Google AI Studio. This is tracked alongside the existing auth/RLS hardening item in `PROJECT_TRACKER.md`.
