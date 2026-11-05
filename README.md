# Setwise

**Every set, remembered.** An offline-first Android strength-training log built with Flutter. No
account, no backend, and every record stays on the device.

## Docs

- [docs/ROADMAP.md](docs/ROADMAP.md) — phases, status, dataset decision
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — layers, folders, key decisions, dependencies
- [docs/DATABASE.md](docs/DATABASE.md) — schema and migration rules
- [docs/DESIGN.md](docs/DESIGN.md) — brand, tokens, design principles

## Develop

Requires Flutter 3.47.x (Dart 3.13).

```bash
flutter pub get
flutter run                     # debug build; the Train tab links to the design-system catalog
flutter analyze
flutter test
dart run flutter_launcher_icons           # after changing assets/branding/icon-*.png
dart run flutter_native_splash:create     # after changing the splash images
```

Brand sources (SVG masters, concept sheets) are in `brand/`. The Archivo font is bundled under the
SIL Open Font License (`assets/fonts/Archivo-OFL.txt`).
