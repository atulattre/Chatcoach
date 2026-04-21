# ChatCoach — AI Dating Coach Flutter App

A Flutter app that helps young people start conversations, understand the other person's mindset, get smart reply suggestions, and rescue dying chats. Powered by Claude AI.

---

## Setup

### 1. Get your Claude API Key
- Go to https://console.anthropic.com
- Create an account → API Keys → Create Key
- Copy the key

### 2. Add your API key
Open `lib/services/claude_service.dart` and replace:
```dart
static const String _apiKey = 'YOUR_CLAUDE_API_KEY_HERE';
```
with your actual key.

### 3. Install Flutter
- https://docs.flutter.dev/get-started/install
- Make sure `flutter doctor` passes

### 4. Run the app
```bash
flutter pub get
flutter run
```

---

## Features

| Screen | What it does |
|---|---|
| Home | Overview, daily tip, quick access |
| Starter | Generate 5 opening messages with tone options |
| Mind Reader | Decode their interest level, attachment style, what they're thinking |
| Reply Helper | Get 3 reply options with timing advice |
| Chat Rescue | Revive dead conversations |

---

## Project Structure

```
lib/
  main.dart                    ← App entry + bottom navigation
  theme/
    app_theme.dart             ← Colors, typography, component styles
  services/
    claude_service.dart        ← All Claude API calls
  widgets/
    common_widgets.dart        ← Shared UI components
  screens/
    home_screen.dart           ← Home with feature cards
    starter_screen.dart        ← Conversation opener generator
    mind_reader_screen.dart    ← Interest & mindset analyzer
    reply_screen.dart          ← Reply suggestions + chat rescue
```

---

## Adding More Features

### Chat Health Score
Add a new screen that calls `ClaudeService.scoreHealth()` and displays:
- Overall score meter
- 5 sub-scores (balance, attraction, depth, etc.)
- Biggest mistake + quick fixes

### Profile Bio Builder
Add a new screen for bio optimization (WhatsApp, Tinder, Instagram, LinkedIn).

---

## Tech Stack

- Flutter 3.x / Dart 3
- `http` — API calls to Claude
- `flutter_animate` — smooth animations
- `google_fonts` — Inter font
- `shared_preferences` — local storage

---

## Important Notes

- **Never commit your API key** to git. Use environment variables or a `.env` file in production.
- The app calls Claude API directly from the device. For production, route through your own backend.
- Claude API costs ~$0.003 per request on Sonnet. Budget accordingly.
