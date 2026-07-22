<div align="center">

<img src="icon.png" alt="Ethereal Vault" width="120" />

# Ethereal Vault

**A private, offline-first password manager built with Flutter.**

Your secrets never leave your device. No account, no cloud, no telemetry — just a
vault encrypted with a master password only you know.

[![Flutter](https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%C2%B7%20iOS%20-5A5A5A)](#-platforms)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## ✨ Overview

Ethereal Vault keeps your logins, PINs, and secret codes in a single encrypted
file stored **only on your device**. The vault is sealed with a key derived from
your master password — the app has no server, no sync, and no way to read your
data without that password. Unlock with your master password or biometrics,
generate strong passwords, keep an eye on your security health, and take
encrypted backups when you want them.

> **Zero-knowledge by design:** the master password is never stored. If you lose
> it, the vault cannot be recovered — not by us, not by anyone.

## 🔐 Security model

| Layer | Implementation |
|-------|----------------|
| **Key derivation** | PBKDF2-HMAC-SHA256, 120,000 iterations, per-vault random 16-byte salt |
| **Encryption** | AES-256-GCM (authenticated) — tampering or a wrong password fails the MAC check |
| **Storage** | Single versioned envelope written to the app's private documents directory (`vault.enc`) |
| **Biometric unlock** | Master password held in the OS keystore/Keychain via `flutter_secure_storage`, released only after a device biometric prompt |
| **Auto-lock** | Vault re-locks after a configurable idle/background delay |
| **Clipboard hygiene** | Copied passwords are wiped from the clipboard after a configurable timeout |
| **Randomness** | All keys, salts, nonces, and generated passwords use a CSPRNG (`Random.secure()`) |

The master key is derived **once** at unlock and reused in memory for saves, so
routine edits stay fast without weakening the derivation cost. It is dropped the
moment the vault locks.

## 🚀 Features

**Vault & organization**
- 🔑 Two entry types: full **logins** (title, username, password, website, notes) and standalone **secrets** (PINs, codes, license keys)
- 🗂️ Categories, tags, favorites, and per-entry icons
- 🔎 Fast dashboard with search and filtering
- 🕓 "Last opened" tracking for each entry

**Security & tools**
- 🎲 **Password generator** — length up to 32, toggle upper/lower/numbers/symbols, guarantees at least one of each enabled class
- 📊 **Security health** — at-a-glance strong/weak password breakdown and a live strength meter
- 🔁 **Change master password** with safe re-keying of the whole vault
- 🔒 Biometric unlock, idle auto-lock, and clipboard auto-clear

**Backup & portability**
- 💾 **Encrypted export** of your vault as a portable file
- 📥 **Restore / import** with either *replace* or *merge* (de-duplicating) strategies

**Experience**
- 🌗 Light, dark, and system themes with a glassmorphic UI
- 🌍 Localized in **English** and **Romanian**
- ✨ Smooth page transitions and haptic feedback

## 📱 Platforms

Built with Flutter, so it targets **Android, iOS, Windows, macOS, Linux, and the
web** from one codebase. Android is the primary release target (see
[Releases](#-releases--signing)); the other platforms build from source.

## 🛠️ Tech stack

- **Framework:** Flutter · Dart
- **State management:** [Riverpod](https://riverpod.dev)
- **Navigation:** [go_router](https://pub.dev/packages/go_router)
- **Crypto:** [`cryptography`](https://pub.dev/packages/cryptography) (PBKDF2, AES-GCM)
- **Secure storage:** [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) · [`local_auth`](https://pub.dev/packages/local_auth)
- **Also:** `shared_preferences`, `path_provider`, `file_picker`, `google_fonts`, `flutter_slidable`

## 🏁 Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) **3.11+** (Dart 3.11+)
- A JDK 17 (Android builds) and platform toolchains as needed (Android Studio / Xcode)

### Run it

```bash
git clone https://github.com/yuuge7/ethereal_vault.git
cd ethereal_vault
flutter pub get
flutter run
```

### Build a release

```bash
flutter build apk --release      # Android
flutter build appbundle --release
flutter build windows --release  # or macos / linux / web / ipa
```

## 📂 Project structure

```
lib/
├─ main.dart              # App entry, router, lifecycle-driven auto-lock
├─ models/                # VaultEntry data model
├─ vault/                 # Crypto envelope, vault notifier, file paths
├─ providers/             # Riverpod: theme, locale, security settings
├─ screens/               # Onboarding, unlock, dashboard, generator, backup, stats…
├─ widgets/               # Glass container, strength meter, buttons, fields
├─ theme/                 # Colors & theming
└─ l10n/                  # English + Romanian localization
```

## 📦 Releases & signing

Every push to `main` runs [`.github/workflows/release.yml`](.github/workflows/release.yml),
which builds a signed APK and publishes a GitHub Release named
`Ethereal Vault v1.<build>`.

## 🤝 Contributing

Issues and pull requests are welcome. Please run `flutter analyze` and
`flutter test` before opening a PR.

## 📄 License

Released under the [MIT License](LICENSE).

---

<div align="center">
<sub>Built with Flutter. Your data stays yours.</sub>
</div>
