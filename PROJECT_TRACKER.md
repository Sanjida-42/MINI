# MINI-PAW — Project Tracker

Pet Care App · Flutter + Firebase Auth + Supabase (data/storage/realtime)

> Status legend: ✅ Done · 🔧 In Progress · ⬜ Pending · 🔴 Blocker
> "Verified" = confirmed against source on 2026-06-09.

---

## ✅ Done (verified)

- [x] **Project foundation** — pubspec, env config, themes (light/dark), routes, splash/onboarding
      <br>`lib/main.dart`, `lib/config/app_config.dart`, `lib/services/theme_manager.dart`
- [x] **Firebase + Supabase integration** — initialized at startup
      <br>`lib/main.dart:33-37`, `lib/services/supabase_service.dart`, `lib/firebase_options.dart`
- [x] **Authentication flow** — signup, login, change password, profile creation
      <br>`lib/services/auth_service.dart`, `lib/screens/login.dart`, `signup.dart`, `change_password.dart`
- [x] **Home feed** — articles, search, category filter, **realtime subscription** (verified `stream()` `home.dart:82`)
      <br>`lib/screens/home.dart`, `lib/services/article_service.dart`, `lib/screens/search_screen.dart`
- [x] **Community forum** — post creation, comments, likes, refresh
      <br>`lib/screens/forum.dart`, `lib/screens/add_post.dart`, `lib/services/post_service.dart`
- [x] **Vet Locator scaffolding** — map (flutter_map), expandable list, phone dialer (url_launcher)
      <br>`lib/screens/vet_locator.dart` *(data still hardcoded — see In Progress)*
- [x] **Disease Encyclopedia scaffolding** — categories, detail sheets
      <br>`lib/screens/disease.dart` *(data still hardcoded — see In Progress)*
- [x] **Adoption marketplace** — listing grid, details, add/edit (full CRUD verified)
      <br>`lib/screens/adoption/adoption_list.dart`, `add_adoption.dart`, `lib/services/adoption_service.dart`
- [x] **Chat foundation** — Supabase realtime message tracking + fetching
      <br>`lib/screens/chat/chat_screens.dart`, `lib/services/message_service.dart`
- [x] **Profile** — view, edit, avatar upload to Supabase Storage
      <br>`lib/screens/profile.dart`, `lib/services/user_service.dart`, `lib/services/storage_service.dart`
- [x] **Settings** — dark mode toggle, logout, static policy screens
      <br>`lib/screens/settings.dart`, `lib/screens/privacy_policy.dart`
- [x] **Backend setup** — SQL tables, RLS, RPCs (`increment/decrement_post_likes`), Storage buckets

---

## ✅ Done — June 2026 feature wave (Vet Locator / Home Feed / Health Tracker)

- [x] **Vet Locator — real Dhaka data (JSON, no backend)** — 16 real clinics across 10 areas in `assets/data/vet_clinics.json`; `flutter_map` markers, area filter, search, **"Near Me"** GPS distance sort (geolocator + haversine), Call / Directions / Open-in-Google-Maps deep links; responsive two-pane on web.
      <br>`lib/screens/vet_locator.dart`, `lib/models/vet_clinic.dart`, `lib/services/vet_repository.dart`, `lib/services/location_service.dart`, `lib/core/geo.dart`
- [x] **Home Feed completion** — published-only filter, Featured carousel, shimmer loading, debounced search, responsive multi-column grid; typed `Article` model.
      <br>`lib/screens/home.dart`, `lib/services/article_service.dart`, `lib/models/article.dart`
- [x] **Pet Health Tracker (new module)** — pets CRUD + photo, tabbed dashboard (Overview / Vaccinations / Medications / Weight), `fl_chart` weight graph, overdue/due-soon badges, **real scheduled local notifications** (vaccine one-shot + daily med reminder, web-guarded).
      <br>`lib/screens/health/**`, `lib/models/{pet,vaccination,medication,weight_log}.dart`, `lib/services/{pet_service,health_service,notification_service}.dart`, `docs/db/health_tracker.sql`
      <br>⚠️ Requires running `docs/db/health_tracker.sql` in Supabase. RLS deferred per decision (app-enforced ownership via Firebase UID).
- [x] **Cross-cutting foundation** — responsive helpers, debouncer, due-status, shared widgets (SectionHeader/EmptyState/LoadingBox).
      <br>`lib/core/**`, `lib/widgets/shared/**`

---

## 🔧 In Progress (verified)

- [x] **Disease Encyclopedia — live data (JSON)** — 16 real pet diseases (5 categories) in `assets/data/diseases.json`; dynamic category chips, search across name/symptoms/description, responsive grid, rich detail sheet (Overview/Symptoms/Causes/Treatment/Prevention + severity + vet disclaimer).
      <br>`lib/screens/disease.dart`, `lib/models/disease.dart`, `lib/services/disease_repository.dart`
- [x] **Chat system — realtime, real users** — conversation list with real names, last message, **unread badges**, **live online presence** (Supabase Realtime presence); detail screen takes real participant (removed `demo-user-id`), marks read on open, realtime messages; "Message owner" entry point from adoption listings.
      <br>`lib/screens/chat/chat_screens.dart`, `lib/services/message_service.dart`, `lib/services/presence_service.dart`, `lib/models/{chat_message,conversation}.dart`
- [x] **Notifications — real realtime feed** — Supabase `notifications` table; app-side inserts on **message / comment / like**; feed with unread styling, tap-to-navigate, mark-all-read, **realtime subscription**; live **unread badge** on the home bell.
      <br>`lib/screens/notifications.dart`, `lib/services/notification_feed_service.dart`, `lib/models/app_notification.dart`, `docs/db/notifications_chat.sql`
      <br>⚠️ Requires running `docs/db/notifications_chat.sql` in Supabase.

---

## ⬜ Pending

### Live data migration
- [x] Calculate real vet distances (haversine from user location)
- [x] Actual GPS integration (Geolocator "Near Me")
- [x] Show published-only articles in feed

### Enhanced forum
- [ ] Reporting & bans (moderation)
- [x] Image attachments (done)
- [x] Tags (done — add on create, #chips, tag filter)
- [x] Mentions (done — @highlight + best-effort mention notification)

### Enhanced chat
- [x] Unread badges (done)
- [x] Online/presence status (done — Supabase Realtime presence)
- [x] Real user linking (done)
- [x] Image messages (done — send + display + full-screen viewer)

### Enhanced adoption
- [x] Advanced filters (done — search by name/breed/area, responsive grid)
- [ ] Adoption requests
- [x] Favorites (done — ♥ save + Favorites filter)
- [ ] Shelter integration

### New modules
- [ ] **Service Marketplace** — grooming, boarding, reviews, booking
- [x] **Pet Events Calendar** — month calendar (`table_calendar`) with event markers, category filter, create-event (date/time/photo/GPS), event detail with embedded map + Get Directions, **RSVP** (going/interested) + live going-count; responsive (calendar+list side-by-side on web, stacked on mobile). See `feature-check.md`.
      <br>`lib/screens/events/**`, `lib/models/event.dart`, `lib/services/event_service.dart`, `docs/db/events.sql`
      <br>⚠️ Requires running `docs/db/events.sql` in Supabase.
- [x] **Pet Health Tracker** — vaccinations, medication logs, weight charts (done — see June 2026 feature wave above)
- [x] **Emergency & Safety** — SOS actions (call nearest emergency vet / 999 / share live location), Toxic Foods lookup (16 real foods, JSON), Lost & Found board (Supabase). See `feature-check.md`.
      <br>`lib/screens/emergency/**`, `lib/models/{toxic_food,lost_found_post}.dart`, `lib/services/{toxic_food_repository,lost_found_service}.dart`, `assets/data/toxic_foods.json`, `docs/db/lost_found.sql`
      <br>⚠️ Lost & Found requires running `docs/db/lost_found.sql` in Supabase.
- [x] **AI Support** — "Paw Assistant" powered by Google Gemini (free tier). Hard-scoped to pet topics via system-instruction guardrails (refuses personal/off-topic/jailbreaks), vet-safety rules (no diagnosis/dosage, emergencies → vet + Emergency & Safety), Gemini safety settings, **auto pet-context injection** from the Health Tracker, app-feature awareness, suggested prompts, multi-turn session chat, responsive. Graceful "not configured" state when no key.
      <br>`lib/screens/ai/ai_assistant.dart`, `lib/services/ai_service.dart`, `lib/models/ai_message.dart`, `lib/config/app_config.dart`, `docs/GEMINI_SETUP.md`
      <br>⚠️ Needs a free Gemini API key — see `docs/GEMINI_SETUP.md`. No SQL required.
- [ ] **Admin Panel** — dashboard, moderation tools, analytics

### UI/UX overhaul
- [x] Shimmer loading states (done — LoadingBox across new screens)
- [x] Hero animations (done — article image → details, chat image → viewer)

---

## 🔴 Release Blockers (found during code review — not in original list)

- [ ] **Authorization is not enforced server-side.** App uses Firebase Auth for identity but signs into Supabase **anonymously** (`auth_service.dart:35,82`), so Supabase `auth.uid()` is not the Firebase UID. All ownership checks are client-side `.eq('user_id', userId)` filters the caller controls, and `post_service.dart:84` references a `disable_rls.sql` script — i.e. **RLS is disabled**. With the public anon key shipped in `app_config.dart`, the entire DB is readable/writable/deletable by anyone who decompiles the app.
      <br>**Fix path:** either (a) mint Supabase-compatible JWTs from Firebase and write RLS on `auth.uid()`, or (b) migrate to Supabase Auth natively. Must resolve before production.
- [ ] **PII in logs** — emails/UIDs printed via `print()` throughout services; leaks to logcat on release. Guard with `kDebugMode` / a logger.
- [ ] **Startup errors swallowed** — `main.dart:40-43` catches init failure but shows a blank screen with no error UI/retry.

---

## Notes
- Tech stack: Flutter (Material 3, google_fonts), Firebase Auth, Supabase (Postgres + Realtime + Storage), flutter_map, url_launcher.
- 35 Dart files under `lib/`. Architecture: `screens/` (UI) → `services/` (data) → Supabase/Firebase.
- This tracker mirrors the agreed scope; update checkboxes as items land.
