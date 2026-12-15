# Changelog

All notable changes to this project are listed here, in the format of
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

Versions follow [SemVer](https://semver.org), in its 0.x form: the minor
version moves when something you rely on changes or goes, the patch version
for additions and fixes. Every change of libgit2 or mbedTLS is listed, as it may
carry security fixes.

## [Unreleased]

What 0.1.0, the first version, will provide.

### Added

- The Mob plugin `:mob_egit`, which compiles egit's library into the app, with
  **libgit2 1.9.7** and, on Android, **mbedTLS 3.6.7**. HTTPS goes through
  mbedTLS on Android and SecureTransport on iOS.
- Targets: Android arm64, arm32 and x86_64. The manifest also describes iOS
  devices and simulators, which have not been built yet.
- `MobEgit.Network`, egit's network hook: an operation that fails because the
  app is in the background is answered `:deferred`, and runs again when the app
  is active.
- The updatable CA store of Android 14 and later, used when it exists.
- `MobEgit.path/1`, where to keep a repository on the device.
- The `mob_egit.gen_sources` Mix task, for maintainers: the list of libgit2's
  sources, after a new version of it. It is in the repository only, not in the
  package.

[Unreleased]: https://github.com/marmoos-project/mob_egit/commits/master
