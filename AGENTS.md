# MahekSync project guide

## Project at a glance

- Flutter/Dart app (244 Dart files under `lib/`), primarily a Flutter Web owner/management dashboard; Android and iOS targets are also configured.
- Main capabilities include device and purchase inventory, subscriptions, categories and payment methods, reminders, bills, dues, tasks, contacts, maps, weather, movies, security vault (Aegis), image-to-text, and Yuvan/youth management.
- Runtime starts in `lib/main.dart`: initializes preferences and Firebase, enables path-based web URLs, configures Firestore persistence, installs permanent GetX auth/reminder controllers, then starts the app at the splash route.

## Layout

- `lib/app/modules/<feature>/`: feature code, usually split into `views/`, `controllers/`, `bindings/`, and sometimes `widgets/`.
- `lib/app/routes/app_pages.dart` and `app_routes.dart`: GetX route definitions/constants. `DashboardController` owns the dashboard navigation sections and embedded page selection.
- `lib/app/models/`: domain models and JSON/Firestore serialization.
- `lib/app/firestore_utills/`: feature-specific Firestore CRUD/stream helpers (directory spelling is intentional; follow existing imports).
- `lib/app/utils/`, `services/`, `constant/`, `theme/`, `widgets/`, `components/`: shared state/helpers, integrations, constants, theme, and reusable UI.
- `lib/firebase_options.dart`, `firebase.json`: Firebase platform configuration. `assets/` contains images, icons, animations, and fonts; `web/`, `android/`, and `ios/` contain platform shells.
- `test/`: Flutter tests. Root also has deployment tooling and Firebase configuration.

## Architecture and data flow

- Navigation, dependency injection, and most feature state use GetX (`GetMaterialApp`, `GetPage`, `Bindings`, `GetxController`, `Get`, `.obs`, `Obx`/`GetBuilder`). Feature routes normally pair a view with a binding/controller. Dashboard-embedded routes share `DashboardView` and `DashboardBinding`; standalone pages have their own route entries.
- `AuthMiddleware` protects signed-in areas. Splash/auth flow resolves the owner profile; owner identity is also held in `MahekConstant` and Firebase Auth. Keep route access and owner-scoped data behavior consistent when adding features.
- Theme is the notable Provider/`ChangeNotifier` exception: `DarkThemeProvider` persists dark/light/system preference and `AppTheme` defines Material themes. Do not introduce another global state approach without a clear feature need.
- Firebase Auth and Cloud Firestore are the primary backend. `FireStoreUtils` provides shared owner/auth helpers; feature `*_firestore_utils.dart` files contain collection operations and realtime streams. Collection names live in `CollectionName` (`lib/app/constant/collection_name.dart`). Models own Firestore serialization.
- ImageKit uploads are wrapped by `ImageKitAPI`; weather has a separate API service. Platform-specific web behavior should use existing web/stub facades (for example `app/utils/web_history.dart`) rather than importing browser-only APIs into shared code.

## UI and responsive behavior

- Follow the existing polished dashboard style: themed surfaces, reusable `AppThemeData` colors/`AppTheme`, shared buttons/text/widgets, and bundled font families. Prefer existing shared components over new one-off styles.
- The app targets mobile through large desktop. `MahekResponsive` has current breakpoints at 600/900/1200/1440/1920 px and legacy compatibility helpers at 650/1100 px; some existing screens still use the compatibility thresholds. Check the surrounding screen before choosing helpers, and avoid hard-coded desktop-only layouts.
- Use constraints/available width for tables, grids, navigation, and dialogs. Verify long text, narrow widths, and overflow-sensitive tables when changing responsive UI.
- The visual system includes light/dark themes, SVG icons, cached network images, charts, animation, and glass effects. Reuse these where appropriate and preserve keyboard/focus behavior.

## Coding conventions

- Follow `analysis_options.yaml` (`flutter_lints`) and normal Dart formatting. Use `package:maheksync/...` imports for app code where consistent with the file; retain relative imports within established local patterns.
- Keep new feature logic in its module: UI in views/widgets, state and actions in the controller, dependency registration in the binding, persistence in a focused Firestore utility, and schema mapping in the model.
- Use GetX observables for controller state and make widget rebuilds explicit (`Obx`/`GetBuilder`). Dispose text/focus controllers and stream subscriptions in lifecycle hooks; cancel listeners when a controller closes.
- Keep Firestore collection names centralized. Prefer owner-scoped queries, realtime streams where the feature already uses them, and partial document updates when changing one field to avoid overwriting concurrent edits.
- Keep route names in `app_routes.dart` and route registrations/bindings in `app_pages.dart`; update dashboard navigation when the feature belongs in its side navigation. Preserve auth middleware on protected routes.
- Reuse `MahekResponsive`, `ScreenSize`, theme/color/font helpers, and existing widgets. Note that the codebase contains older naming/formatting inconsistencies; follow the local convention rather than broad unrelated cleanup.
- Do not commit secrets or credentials. Firebase configuration is in platform options; external service credentials should be moved to an appropriate secure configuration mechanism when touched.

## Dependencies and commands

- Key dependencies: Flutter/Dart, GetX, Provider, Firebase Core/Auth/Firestore/App Check, ImageKit via HTTP, and UI/media packages including SVG, Lottie, cached images, charts, maps/geolocation, PDF/printing, image/file pickers, and animations. `pubspec.yaml` is authoritative.
- Typical commands: `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter run -d chrome` (web). Run checks relevant to a change and report any environment limitations.
- README is useful for feature/product context, but inspect code and `pubspec.yaml` for current structure and behavior because README sections can lag behind the implementation.
