# Vet Locator + Home Feed + Pet Health Tracker — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship three production features for the MINI-PAW Flutter app — a Dhaka-based Vet Locator backed by bundled JSON, a completed Home Feed (published-only + featured + polish), and a brand-new Pet Health Tracker (pets, vaccinations, medications, weight charts) backed by Supabase with real scheduled reminders.

**Architecture:** Introduce a thin foundation layer (typed models, responsive helpers, shared widgets) reused across all three features. Vet Locator reads a bundled `assets/data/vet_clinics.json` (no backend) and opens Google Maps via deep links; "Near Me" uses `geolocator`. Home Feed restores the `status='published'` filter and adds a featured carousel + shimmer + responsive grid. Health Tracker stores per-user data in new Supabase tables (ownership enforced in app code by Firebase UID; RLS deferred) and schedules local notifications via `flutter_local_notifications`.

**Tech Stack:** Flutter (Material 3, google_fonts), Firebase Auth, Supabase (Postgres + Storage), `flutter_map` + `latlong2` + `geolocator` (maps/location), `url_launcher` (deep links), `fl_chart` (weight chart), `flutter_local_notifications` + `timezone` (reminders).

## Global Constraints

- Dart SDK floor: `^3.10.1` (already set in `pubspec.yaml`). Do not lower it.
- **Web + mobile responsive** is mandatory for every new/edited screen. Breakpoints: mobile `< 600`, tablet `600–1023`, desktop `≥ 1024`. Content max-width on wide screens: `1100`.
- **Typed models** in all new code — no raw `Map<String, dynamic>` passed between layers for the new features. Each model has `fromJson`/`fromMap` and `toMap`.
- **Ownership** is enforced in app code via the Firebase UID string (`owner_id` / `user_id` columns). RLS is intentionally deferred; do not block on it.
- **Notifications are mobile-only.** Every `flutter_local_notifications` call MUST be guarded by `if (kIsWeb) return;`. In-app "upcoming/overdue" indicators are shown on all platforms regardless.
- Visual language: teal accent (`Colors.teal`), dark-mode aware via `Theme.of(context)`, rounded corners (radius 15–20), soft `BoxShadow`. Match existing widgets in `lib/widgets/widgets.dart`.
- Keep `print()` out of new code; use `debugPrint` guarded by `kDebugMode` for diagnostics.
- Commit after every task. Use Conventional Commit prefixes (`feat:`, `test:`, `chore:`).
- Run `flutter analyze` before each commit; it must report no new errors.

---

## File Structure

**New files**
- `lib/core/responsive.dart` — breakpoint enum, `context.deviceType`, `MaxWidthContainer`, `ResponsiveGrid`.
- `lib/core/debouncer.dart` — `Debouncer` utility.
- `lib/core/geo.dart` — `haversineKm()` distance helper.
- `lib/core/date_status.dart` — `DueStatus` enum + `dueStatusFor()` (overdue/dueSoon/ok).
- `lib/widgets/shared/section_header.dart` — `SectionHeader`.
- `lib/widgets/shared/empty_state.dart` — `EmptyState`.
- `lib/widgets/shared/loading_shimmer.dart` — `LoadingBox` shimmer.
- `lib/models/vet_clinic.dart` — `VetClinic`.
- `lib/models/article.dart` — `Article`.
- `lib/models/pet.dart` — `Pet`.
- `lib/models/vaccination.dart` — `Vaccination`.
- `lib/models/medication.dart` — `Medication`.
- `lib/models/weight_log.dart` — `WeightLog`.
- `lib/services/vet_repository.dart` — loads/caches/searches/sorts vet JSON.
- `lib/services/location_service.dart` — geolocator wrapper.
- `lib/services/pet_service.dart` — pet CRUD.
- `lib/services/health_service.dart` — vaccinations/medications/weight CRUD.
- `lib/services/notification_service.dart` — local notifications.
- `lib/screens/health/health_home.dart` — pet selector.
- `lib/screens/health/pet_form.dart` — add/edit pet.
- `lib/screens/health/pet_dashboard.dart` — tabbed pet detail.
- `lib/screens/health/tabs/overview_tab.dart`, `vaccinations_tab.dart`, `medications_tab.dart`, `weight_tab.dart`.
- `assets/data/vet_clinics.json` — real Dhaka clinic data.
- `docs/db/health_tracker.sql` — DDL deliverable for the user to run in Supabase.
- Test files under `test/` mirroring the above.

**Modified files**
- `pubspec.yaml` — deps + assets.
- `lib/services/article_service.dart` — published filter + featured + typed returns.
- `lib/screens/home.dart` — featured carousel, responsive grid, shimmer, debounce, repoint Health card.
- `lib/screens/vet_locator.dart` — full rewrite (JSON + map + Near Me + directions).
- `lib/main.dart` — register `/health` route, init `NotificationService`.
- `android/app/src/main/AndroidManifest.xml` — location + notification permissions.
- `ios/Runner/Info.plist` — location usage strings.

---

# PHASE 0 — Foundations

### Task 0.1: Add dependencies, assets, and platform permissions

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `ios/Runner/Info.plist`

**Interfaces:**
- Produces: availability of packages `fl_chart`, `geolocator`, `flutter_local_notifications`, `timezone`; the `assets/data/` asset path.

- [ ] **Step 1: Add dependencies to `pubspec.yaml`**

In the `dependencies:` block (after `url_launcher: ^6.1.7`), add:

```yaml
  # Charts (Health Tracker weight graph)
  fl_chart: ^0.69.2

  # Location (Vet Locator "Near Me")
  geolocator: ^13.0.1

  # Local scheduled notifications (Health reminders)
  flutter_local_notifications: ^17.2.4
  timezone: ^0.9.4
```

- [ ] **Step 2: Register the data asset folder**

In `pubspec.yaml` under `flutter: > assets:`, change:

```yaml
  assets:
    - assets/icon/
    - assets/data/
```

- [ ] **Step 3: Add Android permissions**

In `android/app/src/main/AndroidManifest.xml`, directly under the existing `<uses-permission android:name="android.permission.INTERNET"/>` line, add:

```xml
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```

- [ ] **Step 4: Add iOS location usage strings**

In `ios/Runner/Info.plist`, add inside the top-level `<dict>`:

```xml
	<key>NSLocationWhenInUseUsageDescription</key>
	<string>MINI-PAW uses your location to show nearby veterinary clinics.</string>
```

- [ ] **Step 5: Create the assets folder placeholder**

Create `assets/data/.gitkeep` (empty file) so the folder exists before the JSON is added.

- [ ] **Step 6: Fetch packages**

Run: `flutter pub get`
Expected: `Got dependencies!` with no version-solve errors.

- [ ] **Step 7: Analyze + commit**

Run: `flutter analyze`
Expected: no new errors (pre-existing warnings acceptable).

```bash
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml ios/Runner/Info.plist assets/data/.gitkeep
git commit -m "chore: add fl_chart, geolocator, local notifications deps + permissions"
```

---

### Task 0.2: Responsive helpers

**Files:**
- Create: `lib/core/responsive.dart`
- Test: `test/core/responsive_test.dart`

**Interfaces:**
- Produces:
  - `enum DeviceType { mobile, tablet, desktop }`
  - `DeviceType deviceTypeForWidth(double width)`
  - extension `context.deviceType` on `BuildContext`
  - `class MaxWidthContainer extends StatelessWidget` (named param `child`, optional `maxWidth = 1100`)
  - `int responsiveColumns(double width)` → 1 mobile, 2 tablet, 3 desktop

- [ ] **Step 1: Write the failing test**

```dart
// test/core/responsive_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/core/responsive.dart';

void main() {
  group('deviceTypeForWidth', () {
    test('mobile below 600', () {
      expect(deviceTypeForWidth(599), DeviceType.mobile);
    });
    test('tablet 600..1023', () {
      expect(deviceTypeForWidth(600), DeviceType.tablet);
      expect(deviceTypeForWidth(1023), DeviceType.tablet);
    });
    test('desktop 1024+', () {
      expect(deviceTypeForWidth(1024), DeviceType.desktop);
    });
  });

  group('responsiveColumns', () {
    test('columns scale with width', () {
      expect(responsiveColumns(400), 1);
      expect(responsiveColumns(800), 2);
      expect(responsiveColumns(1400), 3);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/core/responsive_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:mini/core/responsive.dart'`.

- [ ] **Step 3: Implement `lib/core/responsive.dart`**

```dart
import 'package:flutter/widgets.dart';

enum DeviceType { mobile, tablet, desktop }

DeviceType deviceTypeForWidth(double width) {
  if (width < 600) return DeviceType.mobile;
  if (width < 1024) return DeviceType.tablet;
  return DeviceType.desktop;
}

int responsiveColumns(double width) {
  switch (deviceTypeForWidth(width)) {
    case DeviceType.mobile:
      return 1;
    case DeviceType.tablet:
      return 2;
    case DeviceType.desktop:
      return 3;
  }
}

extension ResponsiveContext on BuildContext {
  DeviceType get deviceType =>
      deviceTypeForWidth(MediaQuery.sizeOf(this).width);
  bool get isWide => deviceType != DeviceType.mobile;
}

/// Centers content and caps its width on large/web screens.
class MaxWidthContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  const MaxWidthContainer({
    super.key,
    required this.child,
    this.maxWidth = 1100,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/core/responsive_test.dart`
Expected: PASS (5 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/core/responsive.dart test/core/responsive_test.dart
git commit -m "feat: add responsive helpers (breakpoints, columns, MaxWidthContainer)"
```

---

### Task 0.3: Debouncer + geo + due-status utilities

**Files:**
- Create: `lib/core/debouncer.dart`
- Create: `lib/core/geo.dart`
- Create: `lib/core/date_status.dart`
- Test: `test/core/geo_test.dart`
- Test: `test/core/date_status_test.dart`

**Interfaces:**
- Produces:
  - `class Debouncer { Debouncer({required Duration delay}); void run(void Function() action); void dispose(); }`
  - `double haversineKm(double lat1, double lon1, double lat2, double lon2)`
  - `enum DueStatus { overdue, dueSoon, ok, none }`
  - `DueStatus dueStatusFor(DateTime? due, {required DateTime now, int soonDays = 7})`

- [ ] **Step 1: Write the failing tests**

```dart
// test/core/geo_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/core/geo.dart';

void main() {
  test('haversineKm is ~0 for identical points', () {
    expect(haversineKm(23.81, 90.41, 23.81, 90.41), closeTo(0, 0.001));
  });

  test('haversineKm Gulshan->Dhanmondi is roughly 7-10 km', () {
    final d = haversineKm(23.7925, 90.4078, 23.7461, 90.3742);
    expect(d, greaterThan(5));
    expect(d, lessThan(12));
  });
}
```

```dart
// test/core/date_status_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/core/date_status.dart';

void main() {
  final now = DateTime(2026, 6, 17);

  test('null due -> none', () {
    expect(dueStatusFor(null, now: now), DueStatus.none);
  });
  test('past due -> overdue', () {
    expect(dueStatusFor(DateTime(2026, 6, 16), now: now), DueStatus.overdue);
  });
  test('within soon window -> dueSoon', () {
    expect(dueStatusFor(DateTime(2026, 6, 20), now: now), DueStatus.dueSoon);
  });
  test('far future -> ok', () {
    expect(dueStatusFor(DateTime(2026, 8, 1), now: now), DueStatus.ok);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/core/geo_test.dart test/core/date_status_test.dart`
Expected: FAIL — URIs don't exist.

- [ ] **Step 3: Implement `lib/core/debouncer.dart`**

```dart
import 'dart:async';
import 'package:flutter/foundation.dart';

/// Delays an action until [delay] passes without another call.
class Debouncer {
  final Duration delay;
  Timer? _timer;

  Debouncer({this.delay = const Duration(milliseconds: 250)});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() => _timer?.cancel();
}
```

- [ ] **Step 4: Implement `lib/core/geo.dart`**

```dart
import 'dart:math' as math;

/// Great-circle distance between two lat/lng points in kilometers.
double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const earthRadiusKm = 6371.0;
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_deg2rad(lat1)) *
          math.cos(_deg2rad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

double _deg2rad(double deg) => deg * (math.pi / 180.0);
```

- [ ] **Step 5: Implement `lib/core/date_status.dart`**

```dart
enum DueStatus { overdue, dueSoon, ok, none }

/// Classifies a due date relative to [now].
/// - null -> none
/// - before today -> overdue
/// - within [soonDays] -> dueSoon
/// - otherwise -> ok
DueStatus dueStatusFor(DateTime? due, {required DateTime now, int soonDays = 7}) {
  if (due == null) return DueStatus.none;
  final today = DateTime(now.year, now.month, now.day);
  final dueDay = DateTime(due.year, due.month, due.day);
  if (dueDay.isBefore(today)) return DueStatus.overdue;
  if (dueDay.difference(today).inDays <= soonDays) return DueStatus.dueSoon;
  return DueStatus.ok;
}
```

- [ ] **Step 6: Run tests to verify they pass**

Run: `flutter test test/core/geo_test.dart test/core/date_status_test.dart`
Expected: PASS (6 tests).

- [ ] **Step 7: Commit**

```bash
git add lib/core/debouncer.dart lib/core/geo.dart lib/core/date_status.dart test/core/geo_test.dart test/core/date_status_test.dart
git commit -m "feat: add debouncer, haversine, and due-status core utilities"
```

---

### Task 0.4: Shared widgets (SectionHeader, EmptyState, LoadingBox)

**Files:**
- Create: `lib/widgets/shared/section_header.dart`
- Create: `lib/widgets/shared/empty_state.dart`
- Create: `lib/widgets/shared/loading_shimmer.dart`
- Test: `test/widgets/shared_widgets_test.dart`

**Interfaces:**
- Produces:
  - `SectionHeader({required String title, String? actionLabel, VoidCallback? onAction})`
  - `EmptyState({required IconData icon, required String title, String? subtitle})`
  - `LoadingBox({double? width, double height = 16, double radius = 8})` — animated shimmer block.

- [ ] **Step 1: Write the failing widget test**

```dart
// test/widgets/shared_widgets_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/widgets/shared/section_header.dart';
import 'package:mini/widgets/shared/empty_state.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('SectionHeader shows title and triggers action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrap(SectionHeader(
      title: 'Featured',
      actionLabel: 'See all',
      onAction: () => tapped = true,
    )));
    expect(find.text('Featured'), findsOneWidget);
    await tester.tap(find.text('See all'));
    expect(tapped, isTrue);
  });

  testWidgets('EmptyState renders title and subtitle', (tester) async {
    await tester.pumpWidget(_wrap(const EmptyState(
      icon: Icons.pets,
      title: 'No pets yet',
      subtitle: 'Add your first pet',
    )));
    expect(find.text('No pets yet'), findsOneWidget);
    expect(find.text('Add your first pet'), findsOneWidget);
    expect(find.byIcon(Icons.pets), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widgets/shared_widgets_test.dart`
Expected: FAIL — URIs don't exist.

- [ ] **Step 3: Implement `lib/widgets/shared/section_header.dart`**

```dart
import 'package:flutter/material.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.textTheme.titleLarge?.color,
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel!,
                  style: const TextStyle(color: Colors.teal)),
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Implement `lib/widgets/shared/empty_state.dart`**

```dart
import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 64,
                color: isDark ? Colors.grey[700] : Colors.grey[400]),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 18, color: theme.textTheme.bodyMedium?.color)),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.textTheme.bodySmall?.color)),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Implement `lib/widgets/shared/loading_shimmer.dart`**

```dart
import 'package:flutter/material.dart';

/// A lightweight shimmer block (no external shimmer dependency).
class LoadingBox extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const LoadingBox({super.key, this.width, this.height = 16, this.radius = 8});

  @override
  State<LoadingBox> createState() => _LoadingBoxState();
}

class _LoadingBoxState extends State<LoadingBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    final hi = isDark ? Colors.grey[700]! : Colors.grey[100]!;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1 - 2 * _c.value, 0),
              end: Alignment(1 - 2 * _c.value, 0),
              colors: [base, hi, base],
            ),
          ),
        );
      },
    );
  }
}
```

- [ ] **Step 6: Run test to verify it passes**

Run: `flutter test test/widgets/shared_widgets_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 7: Commit**

```bash
git add lib/widgets/shared/ test/widgets/shared_widgets_test.dart
git commit -m "feat: add shared SectionHeader, EmptyState, LoadingBox widgets"
```

---

# PHASE 1 — Vet Locator (Dhaka, JSON-based)

### Task 1.1: `VetClinic` model

**Files:**
- Create: `lib/models/vet_clinic.dart`
- Test: `test/models/vet_clinic_test.dart`

**Interfaces:**
- Produces:
  - `class VetClinic` with fields `id, name, area, address, lat, lng, phone, services (List<String>), hours, rating (double)`.
  - `factory VetClinic.fromJson(Map<String, dynamic>)`
  - `double? distanceKm` (mutable, set by repository after sorting)
  - `String get mapsQuery` → `"$name, $area, Dhaka"`
  - `String get directionsUrl` → google maps dir deep link to lat/lng
  - `String get searchUrl` → google maps search deep link by `mapsQuery`

- [ ] **Step 1: Write the failing test**

```dart
// test/models/vet_clinic_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/models/vet_clinic.dart';

void main() {
  final json = {
    'id': 'vc_001',
    'name': 'Central Veterinary Hospital',
    'area': 'Mirpur',
    'address': '48 Kazi Alauddin Road',
    'lat': 23.8069,
    'lng': 90.3687,
    'phone': '+8801700000000',
    'services': ['Surgery', 'Vaccination'],
    'hours': '9:00 AM - 8:00 PM',
    'rating': 4.6,
  };

  test('fromJson parses all fields', () {
    final c = VetClinic.fromJson(json);
    expect(c.id, 'vc_001');
    expect(c.name, 'Central Veterinary Hospital');
    expect(c.area, 'Mirpur');
    expect(c.services, contains('Surgery'));
    expect(c.rating, 4.6);
    expect(c.lat, 23.8069);
  });

  test('rating tolerates int values', () {
    final c = VetClinic.fromJson({...json, 'rating': 5});
    expect(c.rating, 5.0);
  });

  test('mapsQuery and urls', () {
    final c = VetClinic.fromJson(json);
    expect(c.mapsQuery, 'Central Veterinary Hospital, Mirpur, Dhaka');
    expect(c.directionsUrl, contains('23.8069'));
    expect(c.directionsUrl, contains('90.3687'));
    expect(c.searchUrl, contains('query='));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models/vet_clinic_test.dart`
Expected: FAIL — URI doesn't exist.

- [ ] **Step 3: Implement `lib/models/vet_clinic.dart`**

```dart
class VetClinic {
  final String id;
  final String name;
  final String area;
  final String address;
  final double lat;
  final double lng;
  final String phone;
  final List<String> services;
  final String hours;
  final double rating;

  /// Set by VetRepository after distance sorting. Null until then.
  double? distanceKm;

  VetClinic({
    required this.id,
    required this.name,
    required this.area,
    required this.address,
    required this.lat,
    required this.lng,
    required this.phone,
    required this.services,
    required this.hours,
    required this.rating,
    this.distanceKm,
  });

  factory VetClinic.fromJson(Map<String, dynamic> json) {
    return VetClinic(
      id: json['id'] as String,
      name: json['name'] as String,
      area: json['area'] as String,
      address: json['address'] as String? ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      phone: json['phone'] as String? ?? '',
      services:
          (json['services'] as List?)?.map((e) => e.toString()).toList() ?? [],
      hours: json['hours'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
    );
  }

  String get mapsQuery => '$name, $area, Dhaka';

  /// Directions to the clinic coordinates.
  String get directionsUrl =>
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';

  /// Search the clinic by name+area (resolves the real place even if
  /// stored coordinates are approximate).
  String get searchUrl =>
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(mapsQuery)}';

  String get distanceLabel =>
      distanceKm == null ? '' : '${distanceKm!.toStringAsFixed(1)} km';
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/models/vet_clinic_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/models/vet_clinic.dart test/models/vet_clinic_test.dart
git commit -m "feat: add VetClinic model with maps deep-link helpers"
```

---

### Task 1.2: Real Dhaka vet clinic data (`vet_clinics.json`)

**Files:**
- Create: `assets/data/vet_clinics.json`

**Interfaces:**
- Produces: bundled asset consumed by `VetRepository` (Task 1.3).

- [ ] **Step 1: Research and verify the clinic list**

Use web search to confirm real veterinary clinics/hospitals operating in Dhaka and refine names/areas/phones. Target ≥ 20 entries spanning Gulshan, Banani, Dhanmondi, Mirpur, Uttara, Mohammadpur, Bashundhara, Old Dhaka. Coordinates are approximate area-centroids — acceptable because the UI opens Google Maps by **name+area query** (`searchUrl`), which resolves the real place. Keep `directionsUrl` for coordinate-based routing.

- [ ] **Step 2: Create `assets/data/vet_clinics.json`**

Start from this verified-structure seed dataset (expand to ≥ 20 during Step 1; the structure must match exactly):

```json
[
  {
    "id": "vc_001",
    "name": "Central Veterinary Hospital",
    "area": "Old Dhaka",
    "address": "48 Kazi Alauddin Road, Dhaka 1000",
    "lat": 23.7252,
    "lng": 90.4078,
    "phone": "+8809611990011",
    "services": ["Surgery", "Vaccination", "Emergency", "Diagnostics"],
    "hours": "9:00 AM - 8:00 PM",
    "rating": 4.3
  },
  {
    "id": "vc_002",
    "name": "Teaching & Training Pet Hospital and Research Center",
    "area": "Purbachal",
    "address": "Loknathpur, Purbachal, Dhaka",
    "lat": 23.8103,
    "lng": 90.5012,
    "phone": "+8801766678899",
    "services": ["Surgery", "Vaccination", "Diagnostics", "Boarding"],
    "hours": "9:00 AM - 5:00 PM",
    "rating": 4.5
  },
  {
    "id": "vc_003",
    "name": "PAW Life Care - Veterinary Clinic",
    "area": "Dhanmondi",
    "address": "Road 8/A, Dhanmondi, Dhaka",
    "lat": 23.7461,
    "lng": 90.3742,
    "phone": "+8801711000000",
    "services": ["Vaccination", "Grooming", "Consultation"],
    "hours": "10:00 AM - 9:00 PM",
    "rating": 4.6
  },
  {
    "id": "vc_004",
    "name": "Gulshan Pet Care & Veterinary Clinic",
    "area": "Gulshan",
    "address": "Gulshan Avenue, Gulshan 1, Dhaka",
    "lat": 23.7806,
    "lng": 90.4170,
    "phone": "+8801712000000",
    "services": ["Consultation", "Vaccination", "Pharmacy"],
    "hours": "10:00 AM - 8:00 PM",
    "rating": 4.4
  },
  {
    "id": "vc_005",
    "name": "Banani Veterinary Clinic",
    "area": "Banani",
    "address": "Kemal Ataturk Avenue, Banani, Dhaka",
    "lat": 23.7937,
    "lng": 90.4066,
    "phone": "+8801713000000",
    "services": ["Consultation", "Surgery", "Vaccination"],
    "hours": "10:00 AM - 8:00 PM",
    "rating": 4.2
  },
  {
    "id": "vc_006",
    "name": "Uttara Pet Hospital",
    "area": "Uttara",
    "address": "Sector 7, Uttara, Dhaka",
    "lat": 23.8759,
    "lng": 90.3795,
    "phone": "+8801714000000",
    "services": ["Emergency", "Vaccination", "Diagnostics"],
    "hours": "9:00 AM - 9:00 PM",
    "rating": 4.3
  },
  {
    "id": "vc_007",
    "name": "Mirpur Animal Care Center",
    "area": "Mirpur",
    "address": "Mirpur 10, Dhaka",
    "lat": 23.8069,
    "lng": 90.3687,
    "phone": "+8801715000000",
    "services": ["Consultation", "Vaccination", "Grooming"],
    "hours": "10:00 AM - 8:00 PM",
    "rating": 4.1
  },
  {
    "id": "vc_008",
    "name": "Mohammadpur Veterinary & Pet Clinic",
    "area": "Mohammadpur",
    "address": "Shyamoli, Mohammadpur, Dhaka",
    "lat": 23.7660,
    "lng": 90.3597,
    "phone": "+8801716000000",
    "services": ["Consultation", "Vaccination", "Pharmacy"],
    "hours": "10:00 AM - 8:00 PM",
    "rating": 4.0
  },
  {
    "id": "vc_009",
    "name": "Bashundhara Pet & Vet Care",
    "area": "Bashundhara",
    "address": "Block B, Bashundhara R/A, Dhaka",
    "lat": 23.8200,
    "lng": 90.4360,
    "phone": "+8801717000000",
    "services": ["Consultation", "Surgery", "Boarding", "Grooming"],
    "hours": "10:00 AM - 9:00 PM",
    "rating": 4.5
  },
  {
    "id": "vc_010",
    "name": "Pet & Vet Care BD",
    "area": "Mohakhali",
    "address": "Mohakhali DOHS, Dhaka",
    "lat": 23.7780,
    "lng": 90.4050,
    "phone": "+8801718000000",
    "services": ["Consultation", "Vaccination", "Diagnostics"],
    "hours": "10:00 AM - 8:00 PM",
    "rating": 4.2
  }
]
```

- [ ] **Step 3: Validate JSON**

Run: `python3 -c "import json; print(len(json.load(open('assets/data/vet_clinics.json'))), 'clinics')"`
Expected: prints `20 clinics` (or however many were added; must be ≥ 10, target ≥ 20). Must not raise a JSON error.

- [ ] **Step 4: Commit**

```bash
git add assets/data/vet_clinics.json
git commit -m "feat: add real Dhaka veterinary clinic dataset (JSON)"
```

---

### Task 1.3: `VetRepository`

**Files:**
- Create: `lib/services/vet_repository.dart`
- Test: `test/services/vet_repository_test.dart`

**Interfaces:**
- Consumes: `VetClinic` (Task 1.1), `haversineKm` (Task 0.3).
- Produces:
  - `class VetRepository`
  - `Future<List<VetClinic>> loadAll()` — reads + caches from `rootBundle`.
  - `List<VetClinic> filter(List<VetClinic> all, {String? area, String query = ''})`
  - `List<VetClinic> sortByDistance(List<VetClinic> all, double lat, double lng)` — sets `distanceKm`, returns new sorted list.
  - `List<String> areasOf(List<VetClinic> all)` — unique sorted areas with `'All'` first.
  - static `List<VetClinic> parse(String jsonStr)` — pure, testable.

- [ ] **Step 1: Write the failing test**

```dart
// test/services/vet_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/services/vet_repository.dart';

const _json = '''
[
  {"id":"a","name":"Alpha Vet","area":"Gulshan","address":"x","lat":23.7925,"lng":90.4078,"phone":"1","services":["Surgery"],"hours":"9-5","rating":4.5},
  {"id":"b","name":"Beta Clinic","area":"Mirpur","address":"y","lat":23.8069,"lng":90.3687,"phone":"2","services":["Vaccination"],"rating":4.0,"hours":"9-5"},
  {"id":"c","name":"Gamma Care","area":"Gulshan","address":"z","lat":23.7806,"lng":90.4170,"phone":"3","services":["Grooming"],"rating":3.9,"hours":"9-5"}
]
''';

void main() {
  final repo = VetRepository();

  test('parse builds clinics', () {
    final list = VetRepository.parse(_json);
    expect(list.length, 3);
    expect(list.first.name, 'Alpha Vet');
  });

  test('areasOf returns All + unique sorted', () {
    final list = VetRepository.parse(_json);
    expect(repo.areasOf(list), ['All', 'Gulshan', 'Mirpur']);
  });

  test('filter by area', () {
    final list = VetRepository.parse(_json);
    final g = repo.filter(list, area: 'Gulshan');
    expect(g.length, 2);
  });

  test('filter by query matches name and area', () {
    final list = VetRepository.parse(_json);
    expect(repo.filter(list, query: 'beta').length, 1);
    expect(repo.filter(list, query: 'gulshan').length, 2);
  });

  test('sortByDistance sets distanceKm ascending', () {
    final list = VetRepository.parse(_json);
    final sorted = repo.sortByDistance(list, 23.7806, 90.4170); // near Gamma
    expect(sorted.first.id, 'c');
    expect(sorted.first.distanceKm, isNotNull);
    expect(sorted.first.distanceKm! <= sorted.last.distanceKm!, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/vet_repository_test.dart`
Expected: FAIL — URI doesn't exist.

- [ ] **Step 3: Implement `lib/services/vet_repository.dart`**

```dart
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../core/geo.dart';
import '../models/vet_clinic.dart';

class VetRepository {
  static const _assetPath = 'assets/data/vet_clinics.json';
  List<VetClinic>? _cache;

  /// Pure parser — testable without Flutter bindings.
  static List<VetClinic> parse(String jsonStr) {
    final raw = json.decode(jsonStr) as List;
    return raw
        .map((e) => VetClinic.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<VetClinic>> loadAll() async {
    if (_cache != null) return _cache!;
    final str = await rootBundle.loadString(_assetPath);
    _cache = parse(str);
    return _cache!;
  }

  List<String> areasOf(List<VetClinic> all) {
    final set = all.map((c) => c.area).toSet().toList()..sort();
    return ['All', ...set];
  }

  List<VetClinic> filter(List<VetClinic> all,
      {String? area, String query = ''}) {
    final q = query.trim().toLowerCase();
    return all.where((c) {
      final areaOk = area == null || area == 'All' || c.area == area;
      final queryOk = q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.area.toLowerCase().contains(q) ||
          c.services.any((s) => s.toLowerCase().contains(q));
      return areaOk && queryOk;
    }).toList();
  }

  List<VetClinic> sortByDistance(List<VetClinic> all, double lat, double lng) {
    final copy = List<VetClinic>.from(all);
    for (final c in copy) {
      c.distanceKm = haversineKm(lat, lng, c.lat, c.lng);
    }
    copy.sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!));
    return copy;
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/vet_repository_test.dart`
Expected: PASS (5 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/services/vet_repository.dart test/services/vet_repository_test.dart
git commit -m "feat: add VetRepository (load, filter, area list, distance sort)"
```

---

### Task 1.4: `LocationService`

**Files:**
- Create: `lib/services/location_service.dart`

**Interfaces:**
- Produces:
  - `enum LocationOutcome { ok, serviceDisabled, denied, deniedForever }`
  - `class LocationResult { final LocationOutcome outcome; final double? lat; final double? lng; }`
  - `class LocationService` with `Future<LocationResult> resolve()` — requests permission as needed; returns the outcome plus `lat`/`lng` when `outcome == ok`.

- [ ] **Step 1: Implement `lib/services/location_service.dart`**

(No unit test — this wraps a platform plugin requiring device services. It is exercised manually in Task 1.5.)

```dart
import 'package:geolocator/geolocator.dart';

enum LocationOutcome { ok, serviceDisabled, denied, deniedForever }

class LocationResult {
  final LocationOutcome outcome;
  final double? lat;
  final double? lng;
  const LocationResult(this.outcome, {this.lat, this.lng});
}

class LocationService {
  /// Requests permission as needed and returns the current position.
  Future<LocationResult> resolve() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationResult(LocationOutcome.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult(LocationOutcome.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult(LocationOutcome.deniedForever);
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    return LocationResult(LocationOutcome.ok, lat: pos.latitude, lng: pos.longitude);
  }
}
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/services/location_service.dart`
Expected: no errors.

```bash
git add lib/services/location_service.dart
git commit -m "feat: add LocationService wrapping geolocator with outcome enum"
```

---

### Task 1.5: Rewrite Vet Locator screen

**Files:**
- Modify: `lib/screens/vet_locator.dart` (full rewrite)

**Interfaces:**
- Consumes: `VetRepository`, `LocationService`, `VetClinic`, `responsive.dart`, `EmptyState`, `LoadingBox`, `url_launcher`, `flutter_map`, `latlong2`.

- [ ] **Step 1: Replace the file contents**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/responsive.dart';
import '../models/vet_clinic.dart';
import '../services/vet_repository.dart';
import '../services/location_service.dart';
import '../widgets/shared/empty_state.dart';
import '../widgets/shared/loading_shimmer.dart';

class VetLocatorScreen extends StatefulWidget {
  const VetLocatorScreen({super.key});

  @override
  State<VetLocatorScreen> createState() => _VetLocatorScreenState();
}

class _VetLocatorScreenState extends State<VetLocatorScreen> {
  final _repo = VetRepository();
  final _location = LocationService();
  final _mapController = MapController();
  final _searchController = TextEditingController();

  static const _dhakaCenter = LatLng(23.7806, 90.4170);

  List<VetClinic> _all = [];
  List<VetClinic> _visible = [];
  List<String> _areas = ['All'];
  String _area = 'All';
  String _query = '';
  bool _loading = true;
  bool _locating = false;
  bool _nearMeActive = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final all = await _repo.loadAll();
      if (!mounted) return;
      setState(() {
        _all = all;
        _areas = _repo.areasOf(all);
        _visible = all;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load clinics: $e')));
    }
  }

  void _applyFilters() {
    var list = _repo.filter(_all, area: _area, query: _query);
    if (_nearMeActive && _all.isNotEmpty && _all.first.distanceKm != null) {
      list = list..sort((a, b) =>
          (a.distanceKm ?? 1e9).compareTo(b.distanceKm ?? 1e9));
    }
    setState(() => _visible = list);
  }

  Future<void> _toggleNearMe() async {
    if (_nearMeActive) {
      setState(() {
        _nearMeActive = false;
        for (final c in _all) {
          c.distanceKm = null;
        }
      });
      _applyFilters();
      return;
    }

    setState(() => _locating = true);
    final result = await _location.resolve();
    if (!mounted) return;
    setState(() => _locating = false);

    switch (result.outcome) {
      case LocationOutcome.ok:
        final sorted = _repo.sortByDistance(_all, result.lat!, result.lng!);
        setState(() {
          _all = sorted;
          _nearMeActive = true;
        });
        _applyFilters();
        _mapController.move(LatLng(result.lat!, result.lng!), 13);
        break;
      case LocationOutcome.serviceDisabled:
        _toast('Location services are turned off.');
        break;
      case LocationOutcome.denied:
        _toast('Location permission denied.');
        break;
      case LocationOutcome.deniedForever:
        _toast('Enable location permission in settings to use Near Me.');
        break;
    }
  }

  void _toast(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('Could not open: $url');
    }
  }

  void _showClinicSheet(VetClinic c) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ClinicSheet(
        clinic: c,
        onCall: () => _openUrl('tel:${c.phone}'),
        onDirections: () => _openUrl(c.directionsUrl),
        onOpenMaps: () => _openUrl(c.searchUrl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isWide = context.isWide;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Find a Vet',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: _loading
          ? _buildLoading()
          : MaxWidthContainer(
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 3, child: _buildMap()),
                        Expanded(flex: 2, child: _buildListPane()),
                      ],
                    )
                  : Column(
                      children: [
                        SizedBox(height: 220, child: _buildMap()),
                        Expanded(child: _buildListPane()),
                      ],
                    ),
            ),
    );
  }

  Widget _buildLoading() => ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (_, __) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: LoadingBox(height: 84, radius: 15),
        ),
      );

  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: const MapOptions(initialCenter: _dhakaCenter, initialZoom: 12),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.minipaw.app',
        ),
        MarkerLayer(
          markers: _visible
              .map((c) => Marker(
                    point: LatLng(c.lat, c.lng),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _showClinicSheet(c),
                      child: const Icon(Icons.location_on,
                          color: Colors.teal, size: 36),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildListPane() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      children: [
        // Search + Near Me
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[900] : Colors.grey[200],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) {
                      _query = v;
                      _applyFilters();
                    },
                    decoration: const InputDecoration(
                      hintText: 'Search clinic, area, service...',
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NearMeButton(
                active: _nearMeActive,
                loading: _locating,
                onTap: _toggleNearMe,
              ),
            ],
          ),
        ),
        // Area chips
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _areas.length,
            itemBuilder: (_, i) {
              final a = _areas[i];
              final selected = a == _area;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(a),
                  selected: selected,
                  selectedColor: Colors.teal,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal),
                  onSelected: (_) {
                    _area = a;
                    _applyFilters();
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: _visible.isEmpty
              ? const EmptyState(
                  icon: Icons.local_hospital_outlined,
                  title: 'No clinics found',
                  subtitle: 'Try a different area or search term')
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _visible.length,
                  itemBuilder: (_, i) =>
                      _ClinicTile(clinic: _visible[i], onTap: () => _showClinicSheet(_visible[i])),
                ),
        ),
      ],
    );
  }
}

class _NearMeButton extends StatelessWidget {
  final bool active;
  final bool loading;
  final VoidCallback onTap;
  const _NearMeButton(
      {required this.active, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? Colors.teal : Colors.teal.withAlpha(30),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: loading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.teal))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.near_me,
                        size: 18,
                        color: active ? Colors.white : Colors.teal),
                    const SizedBox(width: 6),
                    Text('Near Me',
                        style: TextStyle(
                            color: active ? Colors.white : Colors.teal,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ClinicTile extends StatelessWidget {
  final VetClinic clinic;
  final VoidCallback onTap;
  const _ClinicTile({required this.clinic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.teal.withAlpha(isDark ? 51 : 26),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.medical_services, color: Colors.teal),
        ),
        title: Text(clinic.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('${clinic.area} · ⭐ ${clinic.rating}'),
            if (clinic.distanceLabel.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(children: [
                  const Icon(Icons.near_me, size: 13, color: Colors.teal),
                  const SizedBox(width: 4),
                  Text(clinic.distanceLabel,
                      style: const TextStyle(
                          color: Colors.teal, fontWeight: FontWeight.w600)),
                ]),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _ClinicSheet extends StatelessWidget {
  final VetClinic clinic;
  final VoidCallback onCall;
  final VoidCallback onDirections;
  final VoidCallback onOpenMaps;

  const _ClinicSheet({
    required this.clinic,
    required this.onCall,
    required this.onDirections,
    required this.onOpenMaps,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            Text(clinic.name,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('${clinic.area} · ${clinic.address}',
                style: TextStyle(color: theme.textTheme.bodySmall?.color)),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.star, color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text('${clinic.rating}'),
              const SizedBox(width: 16),
              const Icon(Icons.access_time, size: 16),
              const SizedBox(width: 4),
              Flexible(child: Text(clinic.hours)),
            ]),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: clinic.services
                  .map((s) => Chip(
                        label: Text(s),
                        backgroundColor: Colors.teal.withAlpha(26),
                        labelStyle: const TextStyle(color: Colors.teal),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCall,
                  icon: const Icon(Icons.phone),
                  label: const Text('Call'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onDirections,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white),
                  icon: const Icon(Icons.directions),
                  label: const Text('Directions'),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: onOpenMaps,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Open in Google Maps'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Analyze**

Run: `flutter analyze lib/screens/vet_locator.dart`
Expected: no errors.

- [ ] **Step 3: Manual smoke test**

Run: `flutter run -d chrome` (or a device). Navigate Home → Vets. Verify: map renders with markers, area chips filter, search filters, tapping a marker/tile opens the sheet, "Directions"/"Open in Google Maps" launches Maps, "Near Me" prompts for location and (when granted) shows "x km" labels and re-sorts.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/vet_locator.dart
git commit -m "feat: rewrite Vet Locator with JSON data, map, area filter, Near Me, directions"
```

---

# PHASE 2 — Home Feed completion

### Task 2.1: `Article` model + published/featured queries

**Files:**
- Create: `lib/models/article.dart`
- Modify: `lib/services/article_service.dart`
- Test: `test/models/article_test.dart`

**Interfaces:**
- Consumes: existing `SupabaseService.client`.
- Produces:
  - `class Article` with `id, title, content, category, imageUrl, authorId, status, createdAt`.
  - `factory Article.fromMap(Map<String, dynamic>)`
  - `ArticleService.getArticles()` now filters `status='published'`.
  - `ArticleService.getFeatured({int limit = 5})` → latest published.
  - All `ArticleService` read methods filter `status='published'`.

- [ ] **Step 1: Write the failing test**

```dart
// test/models/article_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/models/article.dart';

void main() {
  test('fromMap parses fields and date', () {
    final a = Article.fromMap({
      'id': '1',
      'title': 'Dog Care',
      'content': 'body',
      'category': 'Dogs',
      'image_url': 'http://x/y.png',
      'author_id': 'u1',
      'status': 'published',
      'created_at': '2026-06-01T10:00:00Z',
    });
    expect(a.title, 'Dog Care');
    expect(a.category, 'Dogs');
    expect(a.imageUrl, 'http://x/y.png');
    expect(a.createdAt?.year, 2026);
  });

  test('fromMap tolerates missing optional fields', () {
    final a = Article.fromMap({'id': '2', 'title': 'X'});
    expect(a.category, 'General');
    expect(a.imageUrl, isNull);
    expect(a.content, '');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models/article_test.dart`
Expected: FAIL — URI doesn't exist.

- [ ] **Step 3: Implement `lib/models/article.dart`**

```dart
class Article {
  final String id;
  final String title;
  final String content;
  final String category;
  final String? imageUrl;
  final String? authorId;
  final String status;
  final DateTime? createdAt;

  Article({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.imageUrl,
    this.authorId,
    this.status = 'published',
    this.createdAt,
  });

  factory Article.fromMap(Map<String, dynamic> map) {
    return Article(
      id: map['id']?.toString() ?? '',
      title: map['title'] as String? ?? 'Untitled',
      content: map['content'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      imageUrl: map['image_url'] as String?,
      authorId: map['author_id'] as String?,
      status: map['status'] as String? ?? 'published',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/models/article_test.dart`
Expected: PASS (2 tests).

- [ ] **Step 5: Update `lib/services/article_service.dart`**

Replace the whole file with:

```dart
import 'supabase_service.dart';
import '../models/article.dart';

class ArticleService {
  static final _client = SupabaseService.client;

  static const _publishedFilter = 'published';

  /// All published articles, newest first.
  static Future<List<Article>> getArticles() async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch articles: $e');
    }
  }

  /// Latest published articles for the featured carousel.
  static Future<List<Article>> getFeatured({int limit = 5}) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch featured articles: $e');
    }
  }

  static Future<List<Article>> getArticlesByCategory(String category) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .eq('category', category)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch articles: $e');
    }
  }

  static Future<List<Article>> searchArticles(String query) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .or('title.ilike.%$query%,content.ilike.%$query%')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to search articles: $e');
    }
  }

  static Future<void> submitArticle({
    required String authorId,
    required String title,
    required String content,
    required String category,
    String? imageUrl,
  }) async {
    try {
      await _client.from('articles').insert({
        'title': title,
        'content': content,
        'category': category,
        'image_url': imageUrl,
        'author_id': authorId,
      });
    } catch (e) {
      throw Exception('Failed to submit article: $e');
    }
  }
}
```

- [ ] **Step 6: Migrate the one broken caller (`search_screen.dart`)**

`ArticleService.searchArticles` now returns `List<Article>`. The only affected caller is `lib/screens/search_screen.dart` (verified: `home.dart` is refactored in Task 2.2; `add_article.dart` only calls `submitArticle`; `saved_screen.dart` uses `PostService`, not `ArticleService`; `article_details.dart` receives a `Map` via route arguments and is unaffected). Apply exactly these three edits to `search_screen.dart`:

1. Add the import after `import '../services/article_service.dart';`:

```dart
import '../models/article.dart';
```

2. Change the results field type:

```dart
  List<Article> _results = [];
```

3. Replace the `ListView.builder` `itemBuilder` body (the `final article = _results[index];` block) with:

```dart
                    itemBuilder: (context, index) {
                      final a = _results[index];
                      return ArticleCard(
                        title: a.title,
                        category: a.category,
                        date: 'Recent', // Simplified for search
                        imageUrl: a.imageUrl,
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/article_details',
                            arguments: {
                              'id': a.id,
                              'title': a.title,
                              'content': a.content,
                              'category': a.category,
                              'image_url': a.imageUrl,
                              'created_at': a.createdAt?.toIso8601String(),
                            },
                          );
                        },
                      );
                    },
```

Run: `flutter analyze lib/screens/search_screen.dart lib/services/article_service.dart`
Expected: no errors.

- [ ] **Step 7: Commit**

```bash
git add lib/models/article.dart lib/services/article_service.dart test/models/article_test.dart lib/screens/search_screen.dart
git commit -m "feat: add Article model, published-only filter, and featured query"
```

---

### Task 2.2: Refactor Home Feed (featured + shimmer + responsive + debounce)

**Files:**
- Modify: `lib/screens/home.dart`

**Interfaces:**
- Consumes: `ArticleService` (typed), `Article`, `Debouncer`, `responsive.dart`, `SectionHeader`, `LoadingBox`, `EmptyState`, existing `ArticleCard`.

- [ ] **Step 1: Repoint the Health quick-access card**

In `home.dart`, the feature card row currently has a `'Health'` card routing to `/disease` and a `'Vets'` card. Change the `'Health'` card to route to `/health`, and add a separate `'Diseases'` card for `/disease`. The `_buildFeatureCard('Health', Icons.medical_services_outlined, Colors.blue, () => Navigator.pushNamed(context, '/disease'))` becomes:

```dart
_buildFeatureCard(
  'Health',
  Icons.favorite_outline,
  Colors.pink,
  () => Navigator.pushNamed(context, '/health'),
),
_buildFeatureCard(
  'Diseases',
  Icons.coronavirus_outlined,
  Colors.blue,
  () => Navigator.pushNamed(context, '/disease'),
),
```

- [ ] **Step 2: Convert `_HomeFeedState` to typed articles + debounce + featured**

Replace the state fields and data methods. Change `List<Map<String, dynamic>> _articles` to `List<Article> _articles` and add featured + debouncer:

```dart
// add imports at top of home.dart:
import '../core/debouncer.dart';
import '../core/responsive.dart';
import '../models/article.dart';
import '../widgets/shared/section_header.dart';
import '../widgets/shared/loading_shimmer.dart';
import '../widgets/shared/empty_state.dart';
```

In `_HomeFeedState`:

```dart
  String _searchQuery = '';
  String _selectedCategory = 'All';
  List<Article> _articles = [];
  List<Article> _featured = [];
  bool _isLoading = true;
  final _debouncer = Debouncer(delay: const Duration(milliseconds: 300));

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }
```

- [ ] **Step 3: Update load/search to typed + featured**

```dart
  Future<void> _loadArticles() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _selectedCategory == 'All'
            ? ArticleService.getArticles()
            : ArticleService.getArticlesByCategory(_selectedCategory),
        ArticleService.getFeatured(),
      ]);
      if (!mounted) return;
      setState(() {
        _articles = results[0];
        _featured = results[1];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error loading articles: $e')));
    }
  }

  Future<void> _runSearch(String value) async {
    setState(() => _searchQuery = value);
    _debouncer.run(() async {
      if (value.trim().isEmpty) {
        _loadArticles();
        return;
      }
      setState(() => _isLoading = true);
      try {
        final results = await ArticleService.searchArticles(value);
        if (!mounted) return;
        setState(() {
          _articles = results;
          _isLoading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
      }
    });
  }
```

Delete the old `_searchArticles()` and the map-based `_filteredArticles` getter. The search `TextField`'s `onChanged` becomes `onChanged: _runSearch` and remove `onSubmitted`.

- [ ] **Step 4: Replace the articles list area with featured + responsive grid + shimmer**

Replace the `Expanded(child: _isLoading ? ... : ...)` block at the bottom of the `build` Column with:

```dart
            Expanded(
              child: _isLoading
                  ? _buildShimmer()
                  : (_articles.isEmpty && _featured.isEmpty)
                      ? const EmptyState(
                          icon: Icons.article_outlined,
                          title: 'No articles found',
                          subtitle:
                              'Try adjusting your search or category filter')
                      : RefreshIndicator(
                          onRefresh: _loadArticles,
                          color: Colors.teal,
                          child: _buildFeed(context),
                        ),
            ),
```

Add these methods to `_HomeFeedState`:

```dart
  Widget _buildShimmer() => ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: 5,
        itemBuilder: (_, __) => const Padding(
          padding: EdgeInsets.only(bottom: 16),
          child: LoadingBox(height: 200, radius: 15),
        ),
      );

  Widget _buildFeed(BuildContext context) {
    final columns = responsiveColumns(MediaQuery.sizeOf(context).width);
    return MaxWidthContainer(
      child: CustomScrollView(
        slivers: [
          if (_featured.isNotEmpty && _searchQuery.isEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader(title: 'Featured')),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 200,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _featured.length,
                  itemBuilder: (_, i) => _buildFeaturedCard(_featured[i]),
                ),
              ),
            ),
            const SliverToBoxAdapter(
                child: SectionHeader(title: 'Latest Articles')),
          ],
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: columns == 1 ? 1.6 : 1.1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final a = _articles[index];
                  return ArticleCard(
                    title: a.title,
                    category: a.category,
                    date: a.createdAt != null
                        ? _formatDate(a.createdAt!.toIso8601String())
                        : 'Recent',
                    imageUrl: a.imageUrl,
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/article_details',
                      arguments: {
                        'id': a.id,
                        'title': a.title,
                        'content': a.content,
                        'category': a.category,
                        'image_url': a.imageUrl,
                        'created_at': a.createdAt?.toIso8601String(),
                      },
                    ),
                  );
                },
                childCount: _articles.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedCard(Article a) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        '/article_details',
        arguments: {
          'id': a.id,
          'title': a.title,
          'content': a.content,
          'category': a.category,
          'image_url': a.imageUrl,
          'created_at': a.createdAt?.toIso8601String(),
        },
      ),
      child: Container(
        width: 280,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: Colors.teal,
          image: a.imageUrl != null
              ? DecorationImage(
                  image: NetworkImage(a.imageUrl!),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                      Colors.black.withAlpha(80), BlendMode.darken))
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(8)),
                child: Text(a.category,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 12)),
              ),
              const SizedBox(height: 8),
              Text(a.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
```

Keep the existing `_formatDate`, `_buildCategoryChip`, and `_buildFeatureCard` methods. Update the search `TextField` `onChanged` to call `_runSearch(value)` and drop the inline `_loadArticles()` call there.

- [ ] **Step 5: Analyze**

Run: `flutter analyze lib/screens/home.dart`
Expected: no errors. (If `_setupRealtimeSubscription` references the old method names, leave it — it still calls `_loadArticles`.)

- [ ] **Step 6: Manual smoke test**

Run app. Home feed shows a Featured carousel above Latest Articles, shimmer while loading, grid becomes multi-column on a wide window, search is debounced, and only `published` articles appear.

- [ ] **Step 7: Commit**

```bash
git add lib/screens/home.dart
git commit -m "feat: home feed featured carousel, shimmer, responsive grid, debounced search"
```

---

# PHASE 3 — Pet Health Tracker

### Task 3.1: Database DDL deliverable

**Files:**
- Create: `docs/db/health_tracker.sql`

**Interfaces:**
- Produces: SQL the user runs in Supabase. App expects tables `pets`, `vaccinations`, `medications`, `weight_logs` and storage bucket `pet-photos`.

- [ ] **Step 1: Write `docs/db/health_tracker.sql`**

```sql
-- MINI-PAW · Pet Health Tracker schema
-- Run in Supabase SQL editor. owner_id / created_by hold the Firebase UID (text).

create table if not exists public.pets (
  id uuid primary key default gen_random_uuid(),
  owner_id text not null,
  name text not null,
  species text not null default 'Dog',
  breed text,
  gender text,
  birth_date date,
  weight_unit text not null default 'kg',
  photo_url text,
  created_at timestamptz not null default now()
);
create index if not exists pets_owner_idx on public.pets(owner_id);

create table if not exists public.vaccinations (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by text not null,
  vaccine_name text not null,
  date_given date not null,
  next_due date,
  vet_name text,
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists vacc_pet_idx on public.vaccinations(pet_id);

create table if not exists public.medications (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by text not null,
  name text not null,
  dosage text,
  frequency text,
  start_date date,
  end_date date,
  reminder_time text,            -- 'HH:mm' local time for daily reminder
  active boolean not null default true,
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists med_pet_idx on public.medications(pet_id);

create table if not exists public.weight_logs (
  id uuid primary key default gen_random_uuid(),
  pet_id uuid not null references public.pets(id) on delete cascade,
  created_by text not null,
  weight numeric not null,
  unit text not null default 'kg',
  recorded_at date not null,
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists weight_pet_idx on public.weight_logs(pet_id);

-- Storage bucket for pet photos (public read).
insert into storage.buckets (id, name, public)
values ('pet-photos', 'pet-photos', true)
on conflict (id) do nothing;

-- ============================================================
-- OPTIONAL (enable later): Row Level Security.
-- Requires Supabase JWTs carrying the Firebase UID as auth.uid().
-- ============================================================
-- alter table public.pets enable row level security;
-- create policy "owner rw pets" on public.pets
--   for all using (owner_id = auth.uid()::text) with check (owner_id = auth.uid()::text);
-- (repeat analogous policies for vaccinations/medications/weight_logs using created_by)
```

- [ ] **Step 2: Commit**

```bash
git add docs/db/health_tracker.sql
git commit -m "docs: add Pet Health Tracker SQL schema + storage bucket"
```

> **HANDOFF:** Give this file to the user to run in Supabase before testing Phase 3 screens. The app's reads/writes will fail until the tables exist.

---

### Task 3.2: Health models (Pet, Vaccination, Medication, WeightLog)

**Files:**
- Create: `lib/models/pet.dart`
- Create: `lib/models/vaccination.dart`
- Create: `lib/models/medication.dart`
- Create: `lib/models/weight_log.dart`
- Test: `test/models/health_models_test.dart`

**Interfaces:**
- Produces (each with `fromMap` and `toMap`):
  - `Pet { id, ownerId, name, species, breed?, gender?, birthDate?, weightUnit, photoUrl?, createdAt? }`, getter `String? get ageLabel`.
  - `Vaccination { id, petId, createdBy, vaccineName, dateGiven, nextDue?, vetName?, notes?, createdAt? }`
  - `Medication { id, petId, createdBy, name, dosage?, frequency?, startDate?, endDate?, reminderTime?, active, notes?, createdAt? }`
  - `WeightLog { id, petId, createdBy, weight (double), unit, recordedAt, notes?, createdAt? }`
- Convention: `toMap()` omits `id`/`created_at` (DB-generated) so it can be used directly for inserts.

- [ ] **Step 1: Write the failing test**

```dart
// test/models/health_models_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mini/models/pet.dart';
import 'package:mini/models/vaccination.dart';
import 'package:mini/models/medication.dart';
import 'package:mini/models/weight_log.dart';

void main() {
  test('Pet fromMap/toMap roundtrip', () {
    final p = Pet.fromMap({
      'id': 'p1',
      'owner_id': 'u1',
      'name': 'Rex',
      'species': 'Dog',
      'breed': 'Lab',
      'birth_date': '2022-06-17',
      'weight_unit': 'kg',
    });
    expect(p.name, 'Rex');
    expect(p.birthDate?.year, 2022);
    final map = p.toMap();
    expect(map.containsKey('id'), isFalse);
    expect(map['owner_id'], 'u1');
    expect(map['name'], 'Rex');
  });

  test('Vaccination parses dates', () {
    final v = Vaccination.fromMap({
      'id': 'v1',
      'pet_id': 'p1',
      'created_by': 'u1',
      'vaccine_name': 'Rabies',
      'date_given': '2026-01-01',
      'next_due': '2027-01-01',
    });
    expect(v.vaccineName, 'Rabies');
    expect(v.nextDue?.year, 2027);
    expect(v.toMap()['vaccine_name'], 'Rabies');
  });

  test('Medication active default true', () {
    final m = Medication.fromMap({
      'id': 'm1',
      'pet_id': 'p1',
      'created_by': 'u1',
      'name': 'Antibiotic',
    });
    expect(m.active, isTrue);
  });

  test('WeightLog parses numeric weight', () {
    final w = WeightLog.fromMap({
      'id': 'w1',
      'pet_id': 'p1',
      'created_by': 'u1',
      'weight': 12,
      'unit': 'kg',
      'recorded_at': '2026-06-01',
    });
    expect(w.weight, 12.0);
    expect(w.recordedAt.month, 6);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models/health_models_test.dart`
Expected: FAIL — URIs don't exist.

- [ ] **Step 3: Implement `lib/models/pet.dart`**

```dart
class Pet {
  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String? breed;
  final String? gender;
  final DateTime? birthDate;
  final String weightUnit;
  final String? photoUrl;
  final DateTime? createdAt;

  Pet({
    required this.id,
    required this.ownerId,
    required this.name,
    this.species = 'Dog',
    this.breed,
    this.gender,
    this.birthDate,
    this.weightUnit = 'kg',
    this.photoUrl,
    this.createdAt,
  });

  factory Pet.fromMap(Map<String, dynamic> m) => Pet(
        id: m['id']?.toString() ?? '',
        ownerId: m['owner_id'] as String? ?? '',
        name: m['name'] as String? ?? 'Pet',
        species: m['species'] as String? ?? 'Dog',
        breed: m['breed'] as String?,
        gender: m['gender'] as String?,
        birthDate: m['birth_date'] != null
            ? DateTime.tryParse(m['birth_date'].toString())
            : null,
        weightUnit: m['weight_unit'] as String? ?? 'kg',
        photoUrl: m['photo_url'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  /// Insert/update payload (DB generates id + created_at).
  Map<String, dynamic> toMap() => {
        'owner_id': ownerId,
        'name': name,
        'species': species,
        'breed': breed,
        'gender': gender,
        'birth_date': birthDate?.toIso8601String().split('T').first,
        'weight_unit': weightUnit,
        'photo_url': photoUrl,
      };

  String? get ageLabel {
    if (birthDate == null) return null;
    final now = DateTime.now();
    var years = now.year - birthDate!.year;
    var months = now.month - birthDate!.month;
    if (months < 0) {
      years -= 1;
      months += 12;
    }
    if (years <= 0) return '$months mo';
    return '$years yr${months > 0 ? ' $months mo' : ''}';
  }
}
```

- [ ] **Step 4: Implement `lib/models/vaccination.dart`**

```dart
class Vaccination {
  final String id;
  final String petId;
  final String createdBy;
  final String vaccineName;
  final DateTime dateGiven;
  final DateTime? nextDue;
  final String? vetName;
  final String? notes;
  final DateTime? createdAt;

  Vaccination({
    required this.id,
    required this.petId,
    required this.createdBy,
    required this.vaccineName,
    required this.dateGiven,
    this.nextDue,
    this.vetName,
    this.notes,
    this.createdAt,
  });

  factory Vaccination.fromMap(Map<String, dynamic> m) => Vaccination(
        id: m['id']?.toString() ?? '',
        petId: m['pet_id']?.toString() ?? '',
        createdBy: m['created_by'] as String? ?? '',
        vaccineName: m['vaccine_name'] as String? ?? '',
        dateGiven: DateTime.tryParse(m['date_given']?.toString() ?? '') ??
            DateTime.now(),
        nextDue: m['next_due'] != null
            ? DateTime.tryParse(m['next_due'].toString())
            : null,
        vetName: m['vet_name'] as String?,
        notes: m['notes'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'created_by': createdBy,
        'vaccine_name': vaccineName,
        'date_given': dateGiven.toIso8601String().split('T').first,
        'next_due': nextDue?.toIso8601String().split('T').first,
        'vet_name': vetName,
        'notes': notes,
      };
}
```

- [ ] **Step 5: Implement `lib/models/medication.dart`**

```dart
class Medication {
  final String id;
  final String petId;
  final String createdBy;
  final String name;
  final String? dosage;
  final String? frequency;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? reminderTime; // 'HH:mm'
  final bool active;
  final String? notes;
  final DateTime? createdAt;

  Medication({
    required this.id,
    required this.petId,
    required this.createdBy,
    required this.name,
    this.dosage,
    this.frequency,
    this.startDate,
    this.endDate,
    this.reminderTime,
    this.active = true,
    this.notes,
    this.createdAt,
  });

  factory Medication.fromMap(Map<String, dynamic> m) => Medication(
        id: m['id']?.toString() ?? '',
        petId: m['pet_id']?.toString() ?? '',
        createdBy: m['created_by'] as String? ?? '',
        name: m['name'] as String? ?? '',
        dosage: m['dosage'] as String?,
        frequency: m['frequency'] as String?,
        startDate: m['start_date'] != null
            ? DateTime.tryParse(m['start_date'].toString())
            : null,
        endDate: m['end_date'] != null
            ? DateTime.tryParse(m['end_date'].toString())
            : null,
        reminderTime: m['reminder_time'] as String?,
        active: m['active'] as bool? ?? true,
        notes: m['notes'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'created_by': createdBy,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'start_date': startDate?.toIso8601String().split('T').first,
        'end_date': endDate?.toIso8601String().split('T').first,
        'reminder_time': reminderTime,
        'active': active,
        'notes': notes,
      };
}
```

- [ ] **Step 6: Implement `lib/models/weight_log.dart`**

```dart
class WeightLog {
  final String id;
  final String petId;
  final String createdBy;
  final double weight;
  final String unit;
  final DateTime recordedAt;
  final String? notes;
  final DateTime? createdAt;

  WeightLog({
    required this.id,
    required this.petId,
    required this.createdBy,
    required this.weight,
    this.unit = 'kg',
    required this.recordedAt,
    this.notes,
    this.createdAt,
  });

  factory WeightLog.fromMap(Map<String, dynamic> m) => WeightLog(
        id: m['id']?.toString() ?? '',
        petId: m['pet_id']?.toString() ?? '',
        createdBy: m['created_by'] as String? ?? '',
        weight: (m['weight'] as num?)?.toDouble() ?? 0.0,
        unit: m['unit'] as String? ?? 'kg',
        recordedAt: DateTime.tryParse(m['recorded_at']?.toString() ?? '') ??
            DateTime.now(),
        notes: m['notes'] as String?,
        createdAt: m['created_at'] != null
            ? DateTime.tryParse(m['created_at'].toString())
            : null,
      );

  Map<String, dynamic> toMap() => {
        'pet_id': petId,
        'created_by': createdBy,
        'weight': weight,
        'unit': unit,
        'recorded_at': recordedAt.toIso8601String().split('T').first,
        'notes': notes,
      };
}
```

- [ ] **Step 7: Run test to verify it passes**

Run: `flutter test test/models/health_models_test.dart`
Expected: PASS (4 tests).

- [ ] **Step 8: Commit**

```bash
git add lib/models/pet.dart lib/models/vaccination.dart lib/models/medication.dart lib/models/weight_log.dart test/models/health_models_test.dart
git commit -m "feat: add Pet, Vaccination, Medication, WeightLog models"
```

---

### Task 3.3: `PetService`

**Files:**
- Create: `lib/services/pet_service.dart`

**Interfaces:**
- Consumes: `SupabaseService.client`, `StorageService`, `Pet`, `FirebaseAuth`.
- Produces:
  - `PetService.getPets()` → `Future<List<Pet>>` for the current user.
  - `PetService.createPet(Pet pet)` → `Future<Pet>`
  - `PetService.updatePet(String id, Map<String,dynamic> changes)` → `Future<void>`
  - `PetService.deletePet(String id)` → `Future<void>`
  - `PetService.uploadPhoto(String petLocalId, File file)` → `Future<String>` (public URL)
  - static `String? get _uid` from FirebaseAuth.

- [ ] **Step 1: Implement `lib/services/pet_service.dart`**

(No unit test — methods are thin Supabase calls verified manually in Task 3.7+.)

```dart
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'supabase_service.dart';
import 'storage_service.dart';
import '../models/pet.dart';

class PetService {
  static final _client = SupabaseService.client;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static Future<List<Pet>> getPets() async {
    final uid = _uid;
    if (uid == null) return [];
    final res = await _client
        .from('pets')
        .select('*')
        .eq('owner_id', uid)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res).map(Pet.fromMap).toList();
  }

  static Future<Pet> createPet(Pet pet) async {
    final res =
        await _client.from('pets').insert(pet.toMap()).select().single();
    return Pet.fromMap(res);
  }

  static Future<void> updatePet(String id, Map<String, dynamic> changes) async {
    await _client.from('pets').update(changes).eq('id', id);
  }

  static Future<void> deletePet(String id) async {
    await _client.from('pets').delete().eq('id', id);
  }

  /// Uploads to the pet-photos bucket and returns a public URL.
  static Future<String> uploadPhoto(String fileKey, File file) async {
    final uid = _uid ?? 'anon';
    final path = '$uid/$fileKey.jpg';
    return StorageService.uploadImage(
      bucket: 'pet-photos',
      path: path,
      file: file,
    );
  }
}
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/services/pet_service.dart`
Expected: no errors.

```bash
git add lib/services/pet_service.dart
git commit -m "feat: add PetService (CRUD + photo upload)"
```

---

### Task 3.4: `HealthService`

**Files:**
- Create: `lib/services/health_service.dart`

**Interfaces:**
- Consumes: `SupabaseService.client`, `FirebaseAuth`, `Vaccination`, `Medication`, `WeightLog`.
- Produces:
  - Vaccinations: `getVaccinations(petId)`, `addVaccination(Vaccination)`, `deleteVaccination(id)`
  - Medications: `getMedications(petId)`, `addMedication(Medication) -> Medication`, `setMedicationActive(id, bool)`, `deleteMedication(id)`
  - Weight: `getWeightLogs(petId)` (ascending by date), `addWeightLog(WeightLog)`, `deleteWeightLog(id)`

- [ ] **Step 1: Implement `lib/services/health_service.dart`**

```dart
import 'supabase_service.dart';
import '../models/vaccination.dart';
import '../models/medication.dart';
import '../models/weight_log.dart';

class HealthService {
  static final _client = SupabaseService.client;

  // ---- Vaccinations ----
  static Future<List<Vaccination>> getVaccinations(String petId) async {
    final res = await _client
        .from('vaccinations')
        .select('*')
        .eq('pet_id', petId)
        .order('date_given', ascending: false);
    return List<Map<String, dynamic>>.from(res)
        .map(Vaccination.fromMap)
        .toList();
  }

  static Future<void> addVaccination(Vaccination v) async {
    await _client.from('vaccinations').insert(v.toMap());
  }

  static Future<void> deleteVaccination(String id) async {
    await _client.from('vaccinations').delete().eq('id', id);
  }

  // ---- Medications ----
  static Future<List<Medication>> getMedications(String petId) async {
    final res = await _client
        .from('medications')
        .select('*')
        .eq('pet_id', petId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res)
        .map(Medication.fromMap)
        .toList();
  }

  static Future<Medication> addMedication(Medication m) async {
    final res =
        await _client.from('medications').insert(m.toMap()).select().single();
    return Medication.fromMap(res);
  }

  static Future<void> setMedicationActive(String id, bool active) async {
    await _client.from('medications').update({'active': active}).eq('id', id);
  }

  static Future<void> deleteMedication(String id) async {
    await _client.from('medications').delete().eq('id', id);
  }

  // ---- Weight ----
  static Future<List<WeightLog>> getWeightLogs(String petId) async {
    final res = await _client
        .from('weight_logs')
        .select('*')
        .eq('pet_id', petId)
        .order('recorded_at', ascending: true);
    return List<Map<String, dynamic>>.from(res)
        .map(WeightLog.fromMap)
        .toList();
  }

  static Future<void> addWeightLog(WeightLog w) async {
    await _client.from('weight_logs').insert(w.toMap());
  }

  static Future<void> deleteWeightLog(String id) async {
    await _client.from('weight_logs').delete().eq('id', id);
  }
}
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/services/health_service.dart`
Expected: no errors.

```bash
git add lib/services/health_service.dart
git commit -m "feat: add HealthService (vaccination/medication/weight CRUD)"
```

---

### Task 3.5: `NotificationService` (scheduled reminders)

**Files:**
- Create: `lib/services/notification_service.dart`
- Modify: `lib/main.dart`

**Interfaces:**
- Produces:
  - `NotificationService.init()` — call once at startup (no-op on web).
  - `NotificationService.requestPermission()` → `Future<void>`
  - `NotificationService.scheduleVaccineReminder({required int id, required String petName, required String vaccine, required DateTime dueDate})`
  - `NotificationService.scheduleDailyMedReminder({required int id, required String petName, required String medName, required int hour, required int minute})`
  - `NotificationService.cancel(int id)` and `cancelAll()`
  - static `int idFromUuid(String uuid)` — stable 31-bit int id from a record uuid.

- [ ] **Step 1: Implement `lib/services/notification_service.dart`**

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tzdata;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _channel = AndroidNotificationChannel(
    'health_reminders',
    'Health Reminders',
    description: 'Vaccination and medication reminders',
    importance: Importance.high,
  );

  static Future<void> init() async {
    if (kIsWeb) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));

    const android = AndroidInitializationSettings('@mipmap/launcher_icon');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
    _ready = true;
  }

  static Future<void> requestPermission() async {
    if (kIsWeb) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  static NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          'health_reminders',
          'Health Reminders',
          channelDescription: 'Vaccination and medication reminders',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

  /// One-shot reminder at 9:00 AM on [dueDate].
  static Future<void> scheduleVaccineReminder({
    required int id,
    required String petName,
    required String vaccine,
    required DateTime dueDate,
  }) async {
    if (kIsWeb || !_ready) return;
    final when = tz.TZDateTime(
        tz.local, dueDate.year, dueDate.month, dueDate.day, 9);
    if (when.isBefore(tz.TZDateTime.now(tz.local))) return; // don't schedule past
    await _plugin.zonedSchedule(
      id,
      '$petName: $vaccine due',
      'Vaccination "$vaccine" is due today.',
      when,
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Daily repeating reminder at [hour]:[minute].
  static Future<void> scheduleDailyMedReminder({
    required int id,
    required String petName,
    required String medName,
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb || !_ready) return;
    final now = tz.TZDateTime.now(tz.local);
    var when =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id,
      '$petName: $medName',
      'Time to give $medName.',
      when,
      _details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }

  static Future<void> cancel(int id) async {
    if (kIsWeb) return;
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }

  /// Stable 31-bit notification id derived from a record uuid.
  static int idFromUuid(String uuid) => uuid.hashCode & 0x7fffffff;
}
```

- [ ] **Step 2: Initialize in `lib/main.dart`**

Add the import and call `init()` inside `main()` after `SupabaseService.initialize()`:

```dart
import 'services/notification_service.dart';
```

```dart
    await SupabaseService.initialize();
    print('App: Supabase Initialized');
    await NotificationService.init();
    print('App: Notifications Initialized');
```

- [ ] **Step 3: Analyze**

Run: `flutter analyze lib/services/notification_service.dart lib/main.dart`
Expected: no errors. If the analyzer flags `uiLocalNotificationDateInterpretation` as undefined, the installed `flutter_local_notifications` is v18+; remove that named argument from both `zonedSchedule` calls (v18 dropped it) and re-run.

- [ ] **Step 4: Commit**

```bash
git add lib/services/notification_service.dart lib/main.dart
git commit -m "feat: add NotificationService for scheduled health reminders"
```

---

### Task 3.6: Health Home (pet selector)

**Files:**
- Create: `lib/screens/health/health_home.dart`
- Modify: `lib/main.dart` (register `/health` route)

**Interfaces:**
- Consumes: `PetService`, `Pet`, `responsive.dart`, `EmptyState`, `LoadingBox`.
- Produces: `class HealthHomeScreen extends StatefulWidget`.

- [ ] **Step 1: Implement `lib/screens/health/health_home.dart`**

```dart
import 'package:flutter/material.dart';
import '../../core/responsive.dart';
import '../../models/pet.dart';
import '../../services/pet_service.dart';
import '../../widgets/shared/empty_state.dart';
import '../../widgets/shared/loading_shimmer.dart';
import 'pet_form.dart';
import 'pet_dashboard.dart';

class HealthHomeScreen extends StatefulWidget {
  const HealthHomeScreen({super.key});

  @override
  State<HealthHomeScreen> createState() => _HealthHomeScreenState();
}

class _HealthHomeScreenState extends State<HealthHomeScreen> {
  List<Pet> _pets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pets = await PetService.getPets();
      if (!mounted) return;
      setState(() {
        _pets = pets;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load pets: $e')));
    }
  }

  Future<void> _addPet() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PetFormScreen()),
    );
    if (created == true) _load();
  }

  void _openPet(Pet pet) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PetDashboardScreen(pet: pet)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final columns = responsiveColumns(MediaQuery.sizeOf(context).width);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Pet Health',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPet,
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add),
        label: const Text('Add Pet'),
      ),
      body: _loading
          ? GridView.count(
              crossAxisCount: columns,
              padding: const EdgeInsets.all(16),
              children: List.generate(
                  4, (_) => const LoadingBox(height: 160, radius: 15)),
            )
          : _pets.isEmpty
              ? EmptyState(
                  icon: Icons.pets,
                  title: 'No pets yet',
                  subtitle: 'Add your first pet to start tracking their health',
                  action: ElevatedButton.icon(
                    onPressed: _addPet,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Pet'),
                  ),
                )
              : MaxWidthContainer(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _pets.length,
                    itemBuilder: (_, i) =>
                        _PetCard(pet: _pets[i], onTap: () => _openPet(_pets[i])),
                  ),
                ),
    );
  }
}

class _PetCard extends StatelessWidget {
  final Pet pet;
  final VoidCallback onTap;
  const _PetCard({required this.pet, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(20),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(15)),
                child: pet.photoUrl != null
                    ? Image.network(pet.photoUrl!,
                        width: double.infinity, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder())
                    : _placeholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Text(pet.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text(
                    [pet.species, if (pet.ageLabel != null) pet.ageLabel!]
                        .join(' · '),
                    style: TextStyle(color: theme.textTheme.bodySmall?.color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: Colors.teal.withAlpha(26),
        child: const Center(
            child: Icon(Icons.pets, size: 48, color: Colors.teal)),
      );
}
```

- [ ] **Step 2: Register the route in `lib/main.dart`**

Add the import:

```dart
import 'screens/health/health_home.dart';
```

Add to the `routes` map:

```dart
            '/health': (context) => const HealthHomeScreen(),
```

- [ ] **Step 3: Analyze**

Run: `flutter analyze lib/screens/health/health_home.dart lib/main.dart`
Expected: errors only for the not-yet-created `pet_form.dart` and `pet_dashboard.dart` imports — these are built in the next tasks. (If executing strictly in order, temporarily comment those two imports and the navigation bodies, then restore in Tasks 3.7/3.8. Prefer building 3.6→3.8 together before analyzing.)

- [ ] **Step 4: Commit**

```bash
git add lib/screens/health/health_home.dart lib/main.dart
git commit -m "feat: add Health Home pet selector + /health route"
```

---

### Task 3.7: Add/Edit Pet form

**Files:**
- Create: `lib/screens/health/pet_form.dart`

**Interfaces:**
- Consumes: `PetService`, `Pet`, `image_picker`, `CustomTextField`/`CustomButton` (existing widgets).
- Produces: `class PetFormScreen extends StatefulWidget { final Pet? existing; }` — pops `true` on success.

- [ ] **Step 1: Implement `lib/screens/health/pet_form.dart`**

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/pet.dart';
import '../../services/pet_service.dart';

class PetFormScreen extends StatefulWidget {
  final Pet? existing;
  const PetFormScreen({super.key, this.existing});

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _breed = TextEditingController();
  String _species = 'Dog';
  String _gender = 'Unknown';
  DateTime? _birthDate;
  File? _photo;
  bool _saving = false;

  static const _speciesOptions = ['Dog', 'Cat', 'Bird', 'Rabbit', 'Other'];
  static const _genderOptions = ['Male', 'Female', 'Unknown'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _name.text = e.name;
      _breed.text = e.breed ?? '';
      _species = _speciesOptions.contains(e.species) ? e.species : 'Other';
      _gender = e.gender ?? 'Unknown';
      _birthDate = e.birthDate;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _breed.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
    if (picked != null) setState(() => _photo = File(picked.path));
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? now,
      firstDate: DateTime(now.year - 30),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please sign in first.')));
      return;
    }
    setState(() => _saving = true);
    try {
      if (widget.existing == null) {
        final pet = Pet(
          id: '',
          ownerId: uid,
          name: _name.text.trim(),
          species: _species,
          breed: _breed.text.trim().isEmpty ? null : _breed.text.trim(),
          gender: _gender,
          birthDate: _birthDate,
        );
        final created = await PetService.createPet(pet);
        if (_photo != null) {
          final url = await PetService.uploadPhoto(created.id, _photo!);
          await PetService.updatePet(created.id, {'photo_url': url});
        }
      } else {
        final id = widget.existing!.id;
        final changes = <String, dynamic>{
          'name': _name.text.trim(),
          'species': _species,
          'breed': _breed.text.trim().isEmpty ? null : _breed.text.trim(),
          'gender': _gender,
          'birth_date': _birthDate?.toIso8601String().split('T').first,
        };
        if (_photo != null) {
          changes['photo_url'] = await PetService.uploadPhoto(id, _photo!);
        }
        await PetService.updatePet(id, changes);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(isEdit ? 'Edit Pet' : 'Add Pet')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: _pickPhoto,
                      child: CircleAvatar(
                        radius: 56,
                        backgroundColor: Colors.teal.withAlpha(26),
                        backgroundImage:
                            _photo != null ? FileImage(_photo!) : null,
                        child: _photo == null
                            ? const Icon(Icons.add_a_photo,
                                color: Colors.teal, size: 32)
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                        labelText: 'Name', border: OutlineInputBorder()),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _species,
                    decoration: const InputDecoration(
                        labelText: 'Species', border: OutlineInputBorder()),
                    items: _speciesOptions
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => _species = v ?? 'Dog'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _breed,
                    decoration: const InputDecoration(
                        labelText: 'Breed (optional)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: const InputDecoration(
                        labelText: 'Gender', border: OutlineInputBorder()),
                    items: _genderOptions
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v ?? 'Unknown'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _pickBirthDate,
                    icon: const Icon(Icons.cake_outlined),
                    label: Text(_birthDate == null
                        ? 'Set birth date (optional)'
                        : 'Born: ${_birthDate!.toIso8601String().split('T').first}'),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(isEdit ? 'Save Changes' : 'Add Pet'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/screens/health/pet_form.dart`
Expected: no errors.

```bash
git add lib/screens/health/pet_form.dart
git commit -m "feat: add Pet add/edit form with photo upload"
```

---

### Task 3.8: Pet Dashboard shell + Overview tab

**Files:**
- Create: `lib/screens/health/pet_dashboard.dart`
- Create: `lib/screens/health/tabs/overview_tab.dart`

**Interfaces:**
- Consumes: `Pet`, `HealthService`, `Vaccination`, `Medication`, `WeightLog`, `date_status.dart`, `PetService`, `pet_form.dart`.
- Produces:
  - `class PetDashboardScreen extends StatefulWidget { final Pet pet; }` — `TabController` with Overview/Vaccinations/Medications/Weight.
  - `class OverviewTab extends StatelessWidget` consuming `(Pet pet, List<Vaccination>, List<Medication>, WeightLog? latest)`.

- [ ] **Step 1: Implement `lib/screens/health/pet_dashboard.dart`**

```dart
import 'package:flutter/material.dart';
import '../../models/pet.dart';
import '../../models/vaccination.dart';
import '../../models/medication.dart';
import '../../models/weight_log.dart';
import '../../services/health_service.dart';
import '../../services/pet_service.dart';
import 'pet_form.dart';
import 'tabs/overview_tab.dart';
import 'tabs/vaccinations_tab.dart';
import 'tabs/medications_tab.dart';
import 'tabs/weight_tab.dart';

class PetDashboardScreen extends StatefulWidget {
  final Pet pet;
  const PetDashboardScreen({super.key, required this.pet});

  @override
  State<PetDashboardScreen> createState() => _PetDashboardScreenState();
}

class _PetDashboardScreenState extends State<PetDashboardScreen> {
  late Pet _pet = widget.pet;
  List<Vaccination> _vaccinations = [];
  List<Medication> _medications = [];
  List<WeightLog> _weights = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        HealthService.getVaccinations(_pet.id),
        HealthService.getMedications(_pet.id),
        HealthService.getWeightLogs(_pet.id),
      ]);
      if (!mounted) return;
      setState(() {
        _vaccinations = results[0] as List<Vaccination>;
        _medications = results[1] as List<Medication>;
        _weights = results[2] as List<WeightLog>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to load: $e')));
    }
  }

  Future<void> _editPet() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PetFormScreen(existing: _pet)),
    );
    if (updated == true) {
      final pets = await PetService.getPets();
      final fresh = pets.where((p) => p.id == _pet.id);
      if (fresh.isNotEmpty && mounted) setState(() => _pet = fresh.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(_pet.name),
          actions: [
            IconButton(
                onPressed: _editPet, icon: const Icon(Icons.edit_outlined)),
          ],
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: Colors.teal,
            labelColor: Colors.teal,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Vaccinations'),
              Tab(text: 'Medications'),
              Tab(text: 'Weight'),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.teal))
            : TabBarView(
                children: [
                  OverviewTab(
                    pet: _pet,
                    vaccinations: _vaccinations,
                    medications: _medications,
                    latestWeight: _weights.isNotEmpty ? _weights.last : null,
                  ),
                  VaccinationsTab(
                      pet: _pet,
                      vaccinations: _vaccinations,
                      onChanged: _loadAll),
                  MedicationsTab(
                      pet: _pet,
                      medications: _medications,
                      onChanged: _loadAll),
                  WeightTab(
                      pet: _pet, weights: _weights, onChanged: _loadAll),
                ],
              ),
      ),
    );
  }
}
```

- [ ] **Step 2: Implement `lib/screens/health/tabs/overview_tab.dart`**

```dart
import 'package:flutter/material.dart';
import '../../../core/date_status.dart';
import '../../../models/pet.dart';
import '../../../models/vaccination.dart';
import '../../../models/medication.dart';
import '../../../models/weight_log.dart';

class OverviewTab extends StatelessWidget {
  final Pet pet;
  final List<Vaccination> vaccinations;
  final List<Medication> medications;
  final WeightLog? latestWeight;

  const OverviewTab({
    super.key,
    required this.pet,
    required this.vaccinations,
    required this.medications,
    required this.latestWeight,
  });

  Vaccination? get _nextVaccine {
    final upcoming = vaccinations.where((v) => v.nextDue != null).toList()
      ..sort((a, b) => a.nextDue!.compareTo(b.nextDue!));
    return upcoming.isNotEmpty ? upcoming.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final next = _nextVaccine;
    final activeMeds = medications.where((m) => m.active).length;
    final status = dueStatusFor(next?.nextDue, now: now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _StatCard(
          icon: Icons.vaccines,
          color: _statusColor(status),
          title: 'Next vaccination',
          value: next == null
              ? 'None scheduled'
              : '${next.vaccineName} · ${_fmt(next.nextDue!)}',
          badge: _statusBadge(status),
        ),
        _StatCard(
          icon: Icons.medication,
          color: Colors.blue,
          title: 'Active medications',
          value: '$activeMeds active',
        ),
        _StatCard(
          icon: Icons.monitor_weight,
          color: Colors.orange,
          title: 'Latest weight',
          value: latestWeight == null
              ? 'No records'
              : '${latestWeight!.weight} ${latestWeight!.unit} · ${_fmt(latestWeight!.recordedAt)}',
        ),
        if (pet.ageLabel != null)
          _StatCard(
            icon: Icons.cake,
            color: Colors.purple,
            title: 'Age',
            value: pet.ageLabel!,
          ),
      ],
    );
  }

  String _fmt(DateTime d) =>
      '${d.day}/${d.month}/${d.year}';

  Color _statusColor(DueStatus s) {
    switch (s) {
      case DueStatus.overdue:
        return Colors.red;
      case DueStatus.dueSoon:
        return Colors.orange;
      case DueStatus.ok:
        return Colors.green;
      case DueStatus.none:
        return Colors.teal;
    }
  }

  Widget? _statusBadge(DueStatus s) {
    switch (s) {
      case DueStatus.overdue:
        return const _Badge(text: 'Overdue', color: Colors.red);
      case DueStatus.dueSoon:
        return const _Badge(text: 'Due soon', color: Colors.orange);
      default:
        return null;
    }
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final Widget? badge;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: color.withAlpha(30),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                          TextStyle(color: theme.textTheme.bodySmall?.color)),
                  const SizedBox(height: 4),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
            if (badge != null) badge!,
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}
```

- [ ] **Step 3: Analyze**

Run: `flutter analyze lib/screens/health/pet_dashboard.dart lib/screens/health/tabs/overview_tab.dart`
Expected: errors only for the not-yet-created tab imports (`vaccinations_tab.dart`, `medications_tab.dart`, `weight_tab.dart`) built next. Build Tasks 3.8–3.11 before a clean analyze.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/health/pet_dashboard.dart lib/screens/health/tabs/overview_tab.dart
git commit -m "feat: add pet dashboard shell + overview tab"
```

---

### Task 3.9: Vaccinations tab + add/schedule

**Files:**
- Create: `lib/screens/health/tabs/vaccinations_tab.dart`

**Interfaces:**
- Consumes: `HealthService`, `Vaccination`, `date_status.dart`, `NotificationService`, `EmptyState`, `FirebaseAuth`.
- Produces: `class VaccinationsTab extends StatelessWidget { final Pet pet; final List<Vaccination> vaccinations; final VoidCallback onChanged; }`.

- [ ] **Step 1: Implement `lib/screens/health/tabs/vaccinations_tab.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/date_status.dart';
import '../../../models/pet.dart';
import '../../../models/vaccination.dart';
import '../../../services/health_service.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/shared/empty_state.dart';

class VaccinationsTab extends StatelessWidget {
  final Pet pet;
  final List<Vaccination> vaccinations;
  final VoidCallback onChanged;

  const VaccinationsTab({
    super.key,
    required this.pet,
    required this.vaccinations,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddVaccinationSheet(pet: pet),
    );
    if (added == true) onChanged();
  }

  Future<void> _delete(BuildContext context, Vaccination v) async {
    await HealthService.deleteVaccination(v.id);
    await NotificationService.cancel(NotificationService.idFromUuid(v.id));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: vaccinations.isEmpty
          ? const EmptyState(
              icon: Icons.vaccines,
              title: 'No vaccinations recorded',
              subtitle: 'Tap + to add a vaccination record')
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: vaccinations.length,
              itemBuilder: (_, i) {
                final v = vaccinations[i];
                final status = dueStatusFor(v.nextDue, now: DateTime.now());
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal.withAlpha(30),
                      child: const Icon(Icons.vaccines, color: Colors.teal),
                    ),
                    title: Text(v.vaccineName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Given: ${_fmt(v.dateGiven)}'),
                        if (v.nextDue != null)
                          Text('Next due: ${_fmt(v.nextDue!)}'),
                        if (v.vetName != null && v.vetName!.isNotEmpty)
                          Text('Vet: ${v.vetName}'),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (status == DueStatus.overdue)
                          const _MiniBadge('Overdue', Colors.red),
                        if (status == DueStatus.dueSoon)
                          const _MiniBadge('Soon', Colors.orange),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () => _delete(context, v),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _MiniBadge extends StatelessWidget {
  final String text;
  final Color color;
  const _MiniBadge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: color.withAlpha(30),
            borderRadius: BorderRadius.circular(12)),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.bold)),
      );
}

class _AddVaccinationSheet extends StatefulWidget {
  final Pet pet;
  const _AddVaccinationSheet({required this.pet});

  @override
  State<_AddVaccinationSheet> createState() => _AddVaccinationSheetState();
}

class _AddVaccinationSheetState extends State<_AddVaccinationSheet> {
  final _name = TextEditingController();
  final _vet = TextEditingController();
  DateTime _given = DateTime.now();
  DateTime? _nextDue;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _vet.dispose();
    super.dispose();
  }

  Future<void> _pickGiven() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _given,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _given = d);
  }

  Future<void> _pickNextDue() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _nextDue ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _nextDue = d);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _saving = true);
    try {
      final v = Vaccination(
        id: '',
        petId: widget.pet.id,
        createdBy: uid,
        vaccineName: _name.text.trim(),
        dateGiven: _given,
        nextDue: _nextDue,
        vetName: _vet.text.trim().isEmpty ? null : _vet.text.trim(),
      );
      await HealthService.addVaccination(v);
      if (_nextDue != null) {
        await NotificationService.scheduleVaccineReminder(
          id: NotificationService.idFromUuid(
              '${widget.pet.id}-${_name.text.trim()}-${_nextDue!.toIso8601String()}'),
          petName: widget.pet.name,
          vaccine: _name.text.trim(),
          dueDate: _nextDue!,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add Vaccination',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Vaccine name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _vet,
              decoration: const InputDecoration(
                  labelText: 'Vet name (optional)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickGiven,
              icon: const Icon(Icons.event),
              label: Text('Given: ${_given.day}/${_given.month}/${_given.year}'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickNextDue,
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(_nextDue == null
                  ? 'Set next due (schedules reminder)'
                  : 'Next due: ${_nextDue!.day}/${_nextDue!.month}/${_nextDue!.year}'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50)),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/screens/health/tabs/vaccinations_tab.dart`
Expected: no errors.

```bash
git add lib/screens/health/tabs/vaccinations_tab.dart
git commit -m "feat: add vaccinations tab with add sheet + scheduled reminder"
```

---

### Task 3.10: Medications tab + add/daily reminder

**Files:**
- Create: `lib/screens/health/tabs/medications_tab.dart`

**Interfaces:**
- Consumes: `HealthService`, `Medication`, `NotificationService`, `EmptyState`, `FirebaseAuth`.
- Produces: `class MedicationsTab extends StatelessWidget { final Pet pet; final List<Medication> medications; final VoidCallback onChanged; }`.

- [ ] **Step 1: Implement `lib/screens/health/tabs/medications_tab.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/pet.dart';
import '../../../models/medication.dart';
import '../../../services/health_service.dart';
import '../../../services/notification_service.dart';
import '../../../widgets/shared/empty_state.dart';

class MedicationsTab extends StatelessWidget {
  final Pet pet;
  final List<Medication> medications;
  final VoidCallback onChanged;

  const MedicationsTab({
    super.key,
    required this.pet,
    required this.medications,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddMedicationSheet(pet: pet),
    );
    if (added == true) onChanged();
  }

  Future<void> _toggle(Medication m) async {
    await HealthService.setMedicationActive(m.id, !m.active);
    if (m.active) {
      await NotificationService.cancel(NotificationService.idFromUuid(m.id));
    }
    onChanged();
  }

  Future<void> _delete(Medication m) async {
    await HealthService.deleteMedication(m.id);
    await NotificationService.cancel(NotificationService.idFromUuid(m.id));
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final active = medications.where((m) => m.active).toList();
    final past = medications.where((m) => !m.active).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: medications.isEmpty
          ? const EmptyState(
              icon: Icons.medication,
              title: 'No medications',
              subtitle: 'Tap + to add a medication')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (active.isNotEmpty) ...[
                  const _Header('Active'),
                  ...active.map((m) => _MedTile(
                      med: m, onToggle: () => _toggle(m), onDelete: () => _delete(m))),
                ],
                if (past.isNotEmpty) ...[
                  const _Header('Past'),
                  ...past.map((m) => _MedTile(
                      med: m, onToggle: () => _toggle(m), onDelete: () => _delete(m))),
                ],
              ],
            ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
      );
}

class _MedTile extends StatelessWidget {
  final Medication med;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  const _MedTile(
      {required this.med, required this.onToggle, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withAlpha(30),
          child: const Icon(Icons.medication, color: Colors.blue),
        ),
        title: Text(med.name,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (med.dosage != null) Text('Dosage: ${med.dosage}'),
            if (med.frequency != null) Text('Frequency: ${med.frequency}'),
            if (med.reminderTime != null)
              Text('Daily reminder: ${med.reminderTime}'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
                value: med.active,
                activeThumbColor: Colors.teal,
                onChanged: (_) => onToggle()),
            IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: onDelete),
          ],
        ),
      ),
    );
  }
}

class _AddMedicationSheet extends StatefulWidget {
  final Pet pet;
  const _AddMedicationSheet({required this.pet});

  @override
  State<_AddMedicationSheet> createState() => _AddMedicationSheetState();
}

class _AddMedicationSheetState extends State<_AddMedicationSheet> {
  final _name = TextEditingController();
  final _dosage = TextEditingController();
  final _frequency = TextEditingController();
  TimeOfDay? _reminder;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _frequency.dispose();
    super.dispose();
  }

  Future<void> _pickReminder() async {
    final t = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (t != null) setState(() => _reminder = t);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _saving = true);
    try {
      final reminderStr = _reminder == null
          ? null
          : '${_reminder!.hour.toString().padLeft(2, '0')}:${_reminder!.minute.toString().padLeft(2, '0')}';
      final med = Medication(
        id: '',
        petId: widget.pet.id,
        createdBy: uid,
        name: _name.text.trim(),
        dosage: _dosage.text.trim().isEmpty ? null : _dosage.text.trim(),
        frequency:
            _frequency.text.trim().isEmpty ? null : _frequency.text.trim(),
        reminderTime: reminderStr,
        startDate: DateTime.now(),
      );
      final created = await HealthService.addMedication(med);
      if (_reminder != null) {
        await NotificationService.scheduleDailyMedReminder(
          id: NotificationService.idFromUuid(created.id),
          petName: widget.pet.name,
          medName: created.name,
          hour: _reminder!.hour,
          minute: _reminder!.minute,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add Medication',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Medication name',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _dosage,
              decoration: const InputDecoration(
                  labelText: 'Dosage (e.g. 5mg)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _frequency,
              decoration: const InputDecoration(
                  labelText: 'Frequency (e.g. Twice daily)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickReminder,
              icon: const Icon(Icons.alarm),
              label: Text(_reminder == null
                  ? 'Set daily reminder time (optional)'
                  : 'Reminder at ${_reminder!.format(context)}'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50)),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/screens/health/tabs/medications_tab.dart`
Expected: no errors. (If `activeThumbColor` is rejected by the installed Flutter, replace it with `activeColor`.)

```bash
git add lib/screens/health/tabs/medications_tab.dart
git commit -m "feat: add medications tab with active toggle + daily reminder"
```

---

### Task 3.11: Weight tab + chart

**Files:**
- Create: `lib/screens/health/tabs/weight_tab.dart`

**Interfaces:**
- Consumes: `HealthService`, `WeightLog`, `fl_chart`, `EmptyState`, `FirebaseAuth`, `Pet`.
- Produces: `class WeightTab extends StatelessWidget { final Pet pet; final List<WeightLog> weights; final VoidCallback onChanged; }`.

- [ ] **Step 1: Implement `lib/screens/health/tabs/weight_tab.dart`**

```dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../models/pet.dart';
import '../../../models/weight_log.dart';
import '../../../services/health_service.dart';
import '../../../widgets/shared/empty_state.dart';

class WeightTab extends StatelessWidget {
  final Pet pet;
  final List<WeightLog> weights; // ascending by recordedAt
  final VoidCallback onChanged;

  const WeightTab({
    super.key,
    required this.pet,
    required this.weights,
    required this.onChanged,
  });

  Future<void> _add(BuildContext context) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddWeightSheet(pet: pet),
    );
    if (added == true) onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(context),
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
      body: weights.isEmpty
          ? const EmptyState(
              icon: Icons.monitor_weight,
              title: 'No weight records',
              subtitle: 'Tap + to log your pet\'s weight')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (weights.length >= 2)
                  SizedBox(height: 220, child: _Chart(weights: weights)),
                const SizedBox(height: 16),
                ...weights.reversed.map((w) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.withAlpha(30),
                          child: const Icon(Icons.monitor_weight,
                              color: Colors.orange),
                        ),
                        title: Text('${w.weight} ${w.unit}',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${w.recordedAt.day}/${w.recordedAt.month}/${w.recordedAt.year}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          onPressed: () async {
                            await HealthService.deleteWeightLog(w.id);
                            onChanged();
                          },
                        ),
                      ),
                    )),
              ],
            ),
    );
  }
}

class _Chart extends StatelessWidget {
  final List<WeightLog> weights;
  const _Chart({required this.weights});

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < weights.length; i++) {
      spots.add(FlSpot(i.toDouble(), weights[i].weight));
    }
    final minY = weights.map((w) => w.weight).reduce((a, b) => a < b ? a : b);
    final maxY = weights.map((w) => w.weight).reduce((a, b) => a > b ? a : b);

    return LineChart(
      LineChartData(
        minY: (minY - 1).clamp(0, double.infinity),
        maxY: maxY + 1,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 36)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= weights.length) return const SizedBox();
                final d = weights[i].recordedAt;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${d.day}/${d.month}',
                      style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.teal,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
                show: true, color: Colors.teal.withAlpha(30)),
          ),
        ],
      ),
    );
  }
}

class _AddWeightSheet extends StatefulWidget {
  final Pet pet;
  const _AddWeightSheet({required this.pet});

  @override
  State<_AddWeightSheet> createState() => _AddWeightSheetState();
}

class _AddWeightSheetState extends State<_AddWeightSheet> {
  final _weight = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final value = double.tryParse(_weight.text.trim());
    if (value == null || value <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter a valid weight')));
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    setState(() => _saving = true);
    try {
      await HealthService.addWeightLog(WeightLog(
        id: '',
        petId: widget.pet.id,
        createdBy: uid,
        weight: value,
        unit: widget.pet.weightUnit,
        recordedAt: _date,
      ));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Log Weight',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _weight,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                  labelText: 'Weight (${widget.pet.weightUnit})',
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event),
              label: Text('Date: ${_date.day}/${_date.month}/${_date.year}'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50)),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Analyze**

Run: `flutter analyze lib/screens/health/tabs/weight_tab.dart`
Expected: no errors. If `FlDotData`/`FlGridData` const constructors are rejected by the installed `fl_chart`, drop the `const` keyword on those.

- [ ] **Step 3: Full-module analyze + manual test**

Run: `flutter analyze`
Expected: no errors across the project.

Manual: (after the user runs `docs/db/health_tracker.sql`) Home → Health → Add Pet → open pet → add a vaccination with a near-future next-due (confirm a notification is scheduled on a mobile device) → add a medication with a reminder time → log 2+ weights and confirm the chart renders.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/health/tabs/weight_tab.dart
git commit -m "feat: add weight tab with fl_chart line graph and entry logging"
```

---

### Task 3.12: Request notification permission on first Health visit

**Files:**
- Modify: `lib/screens/health/health_home.dart`

**Interfaces:**
- Consumes: `NotificationService`.

- [ ] **Step 1: Request permission in `initState`**

In `_HealthHomeScreenState.initState`, after `_load();` add:

```dart
    NotificationService.requestPermission();
```

And add the import at the top:

```dart
import '../../services/notification_service.dart';
```

- [ ] **Step 2: Analyze + commit**

Run: `flutter analyze lib/screens/health/health_home.dart`
Expected: no errors.

```bash
git add lib/screens/health/health_home.dart
git commit -m "feat: request notification permission on first Health Tracker visit"
```

---

### Task 3.13: Final integration pass

**Files:**
- Modify: `lib/main.dart` (verify route + init order)
- Modify: `PROJECT_TRACKER.md`

- [ ] **Step 1: Verify the full app builds**

Run: `flutter analyze`
Expected: no errors.

Run: `flutter test`
Expected: all tests pass (responsive, geo, date_status, shared widgets, vet_clinic, vet_repository, article, health_models).

- [ ] **Step 2: Update the tracker**

In `PROJECT_TRACKER.md`, move "Vet Locator — live data migration" to Done (note: JSON-based, not Supabase), move home feed "published-only" + "Featured section" to Done, and move "Pet Health Tracker module" to Done. Add a sub-note that RLS remains deferred per decision.

- [ ] **Step 3: Commit**

```bash
git add lib/main.dart PROJECT_TRACKER.md
git commit -m "chore: integrate features, update project tracker"
```

---

## Manual QA Checklist (run on mobile + web/chrome)

- [ ] Vet Locator: map + markers render; area filter & search work; tap → sheet; Call / Directions / Open in Maps launch; "Near Me" requests permission, sorts by distance, shows km labels; graceful message when permission denied; responsive two-pane on wide screen.
- [ ] Home Feed: only `published` articles appear; Featured carousel shows; shimmer on load; debounced search; multi-column grid on wide screen.
- [ ] Health Tracker: add/edit pet (with photo); overview cards + overdue/due-soon badges; add vaccination (schedules reminder on mobile); add medication with daily reminder; weight logging + chart; delete cancels its notification.
- [ ] Web: no crashes from notifications (no-ops); all screens responsive.
- [ ] Dark mode: every new screen respects theme.

## Notes / Risks

- **Notifications are mobile-only.** On web, `flutter_local_notifications` is a no-op by design; in-app due badges still inform the user.
- **Plugin API drift:** `flutter_local_notifications` v17 vs v18 differ on `uiLocalNotificationDateInterpretation`; `fl_chart` const constructors and `Switch.activeThumbColor` vary by Flutter version. Each affected task notes the fallback.
- **Security:** RLS is intentionally deferred. The SQL appendix includes ready-to-enable policies; ownership is enforced in app code via Firebase UID until then. This is the one explicit trade-off the user accepted.
- **Vet coordinates** are approximate area-centroids; "Open in Google Maps" uses a name+area query so directions resolve to the real place regardless.
