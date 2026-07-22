# MINI

<p align="center">
  <img src="https://readme-typing-svg.herokuapp.com?font=Poppins&weight=600&size=22&pause=1000&color=0A7E3B&center=true&vCenter=true&width=720&lines=Pet+care+support+platform;Health+tracking+%7C+Emergency+tools+%7C+Realtime+community" alt="Animated subtitle" />
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.10+-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Firebase-Auth-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase Auth" />
  <img src="https://img.shields.io/badge/Supabase-Postgres%20%7C%20Realtime%20%7C%20Storage-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" alt="Supabase" />
  <img src="https://img.shields.io/badge/Status-Active%20Development-0A7E3B?style=for-the-badge" alt="Status" />
</p>

---

## Abstract

MINI is a software engineering project focused on practical pet care support in one application. The system combines education, community interaction, emergency assistance, and pet health management with real-time data features. The implementation targets real-world usability through a responsive interface and a modular service-driven architecture.

## Key Feature Highlights

| Area | Highlight | Value |
|---|---|---|
| Core platform | Authentication, onboarding, profile management, theme support | Stable user access and consistent experience |
| Education and community | Home feed, disease encyclopedia, forum, media, tags, mentions | Structured content and active user engagement |
| Services and mobility | Vet Locator, adoption marketplace, realtime chat, notifications | Practical daily-use tools with live interaction |
| Health and safety | Pet Health Tracker, Emergency and Safety, Events Calendar | Preventive care, urgency support, and planning |
| AI support | Paw Assistant with pet-specific guardrails | Guided assistance with safe response boundaries |

## Project Objectives

- Deliver a unified pet care ecosystem in a single application.
- Support informed decisions through vetted educational content and disease references.
- Improve response time during emergencies with SOS and location-aware tools.
- Enable community collaboration through forum, messaging, and notifications.
- Track pet health records and reminders for preventive care.

## Implemented Feature Set

### Core foundation
- Email/password authentication and profile management
- Onboarding flow and light/dark theme support
- Multi-platform responsive interface

### Content and community
- Home feed with featured content, category filtering, and debounced search
- Disease encyclopedia using curated JSON dataset
- Forum with posts, comments, likes, tags, mentions, and image attachments

### Service modules
- Vet Locator with map, area filtering, and near-me distance sorting
- Adoption marketplace with listing CRUD, search, and favorites
- Realtime chat with unread counters, online presence, and image messages
- Real-time in-app notifications for messaging and community events

### Health and safety modules
- Pet Health Tracker with pets, vaccination logs, medication logs, and weight charts
- Local scheduled reminders for health actions
- Emergency and Safety center with SOS actions, toxic food lookup, and lost-and-found board
- Pet Events Calendar with RSVP, map location pinning, and directions

### AI module
- Paw Assistant powered by Google Gemini
- Pet-scope guardrails and safety-oriented response behavior
- Graceful non-configured fallback state

## Architecture Overview

```mermaid
flowchart LR
    A[Flutter UI Layer] --> B[Service Layer]
    B --> C[Firebase Auth]
    B --> D[Supabase Database]
    B --> E[Supabase Realtime]
    B --> F[Supabase Storage]
    B --> G[Gemini API]
    H[Local JSON Assets] --> A
    I[Local Notifications] --> A
```

## Technology Stack

| Layer | Technology |
|---|---|
| Frontend | Flutter (Material 3) |
| Authentication | Firebase Authentication |
| Backend Data | Supabase Postgres |
| Realtime | Supabase Realtime |
| File Storage | Supabase Storage |
| Mapping and Location | flutter_map, geolocator |
| Notifications | flutter_local_notifications |
| Charts and Analytics UI | fl_chart |
| Calendar UI | table_calendar |
| AI Integration | google_generative_ai (Gemini) |

## Repository Structure

```text
lib/
  config/
  core/
  models/
  screens/
    adoption/
    ai/
    chat/
    emergency/
    events/
    health/
  services/
  widgets/
assets/
  data/
  icon/
docs/
  db/
```

## Environment Requirements

- Flutter SDK 3.10+
- Dart SDK ^3.10.1
- Firebase project for authentication
- Supabase project for database, storage, and realtime
- Emulator, device, or Chrome browser

## Setup and Execution

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Initialize database in Supabase

Run in this order:

1. supabase_setup.sql
2. supabase_functions.sql
3. docs/db/health_tracker.sql
4. docs/db/notifications_chat.sql
5. docs/db/lost_found.sql
6. docs/db/events.sql
7. docs/db/enhancements.sql

### 3. Provide runtime configuration

```bash
flutter run \
  --dart-define=SUPABASE_URL=YOUR_SUPABASE_URL \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY \
  --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY
```

Notes:
- Gemini key is required only for the AI Assistant module.
- Detailed AI setup is available in docs/GEMINI_SETUP.md.

### 4. Run target platforms

```bash
flutter run
```

```bash
flutter run -d chrome
```

## Validation Reference

Feature-level validation steps are maintained in feature-check.md for live demo and QA execution.

## Deployment Note

The project is development and demo ready. For production deployment, server-side authorization and ownership enforcement in Supabase must be fully hardened.

## License

No license file is currently included. Add an explicit license before public distribution.
