# mob_egit: egit as a Mob plugin

A [Mob](https://hexdocs.pm/mob) app gets libgit2 on Android and iOS by adding
this one dependency, with no libgit2 on the device. egit (the NIF and its
Elixir layer, `Egit`) stays its own package; mob_egit adds what a phone
needs:

- the native build: libgit2 and mbedTLS vendored, their build configuration,
  and the plugin manifest that has mob_dev compile them with egit's NIF;
- the Mob side of egit's Elixir layer: the network hook, the Android CA
  store, and where repositories live.

It depends on a fork of [saleyn/egit](https://github.com/saleyn/egit), by
commit, until upstream releases the NIF work and the process layer offered to
it. An app that depends on egit itself too uses the same commit.

## 1. The native build

mob_dev builds the NIF from source, as a `lang: :cpp_archive` plugin NIF
(`MobDev.Plugin.CppArchive`). The one manifest entry
(`priv/mob_plugin.exs`) lists:

- egit's `c_src/git.cpp`, from the dependency (`{:dep, :egit, …}`). Its
  `.hpp` files are found beside it, in `deps/egit/c_src`;
- `c_src/mob_egit_build.c` (§1.2);
- the libgit2 sources of `c_src/libgit2_sources.exs`, and every
  `vendor/mbedtls/library/*.c`.

mob_dev cross-compiles them into one static archive for every target it
builds (Android arm64, arm32, x86_64; iOS device and simulator), checks
that `git_nif_init` is exported, adds it to the driver table and links it
into the app. egit's `on_load` asks for `.../priv/git`, which resolves to
the static entry `git`.

The includes are `c_src` first (it stands in for the headers libgit2's
CMake would generate), then libgit2's and mbedTLS's own.
`vendor/mbedtls/library` is deliberately not an include root: its
`common.h` would shadow libgit2's.

### 1.1 Decisions

| Topic | Choice | Reason |
|---|---|---|
| Package / plugin name | `:mob_egit` | As Mob's plugins (`mob_camera`, `mob_location`); Mix wants the app name to be the dependency's |
| NIF module | `:git`, init symbol `git_nif_init` | egit's `ERL_NIF_INIT(git, …)`; set with `-DSTATIC_ERLANG_NIF_LIBNAME=git` (not `-DSTATIC_ERLANG_NIF`, see mob_dev's NIF guide) |
| libgit2 | v1.9.7 (`vendor/libgit2`) | |
| HTTPS, Android | mbedTLS **3.6 LTS** (`vendor/mbedtls`) | No OpenSSL in the binary to clash with the libcrypto in Mob's OTP |
| HTTPS, iOS | SecureTransport | System TLS and trust store, no extra sources; the `Security` and `CoreFoundation` frameworks |
| SHA1 / SHA256 | libgit2's built-in (collision-detecting SHA1) | No crypto library dependency |
| Regex | `regcomp` | Bundled PCRE2 clashes with ERTS' `libepcre.a` |
| zlib | system `-lz` | Both Mob app builds already link it |
| SSH | off | libssh2 needs its own crypto backend |
| NTLM / Negotiate | off | Not needed; drops `deps/ntlmclient` |
| `std::format` | `-DHAVE_FORMAT -DHAVE_SRCLOC`, `-std=c++20` | NDK and Xcode libc++ have both; egit's `fmt` submodule is not used |
| Mob | reached through `apply/3` | No Mob dependency: mob_egit ties itself to no Mob version, and runs on a host |

**mbedTLS must stay 3.6.** libgit2 v1.9.7's
`src/libgit2/streams/mbedtls.c` uses `mbedtls_ctr_drbg_*` and
`mbedtls_entropy_*`, which mbedTLS 4 moved out of its public API (into
TF-PSA-Crypto). Check that file again on every libgit2 bump.

### 1.2 The build headers, and what is signed

`c_src/` holds what libgit2's and mbedTLS's own builds would generate or
take as options:

- `git2_features.h`: libgit2's build configuration, hand-merged from a
  CMake configure for Android arm64 (API 28), with `GIT_ARCH_64` /
  `GIT_ARCH_32` following the pointer size so that one header serves every
  ABI, and the Darwin differences under `__APPLE__` (SecureTransport,
  `st_mtimespec`, `getloadavg(3)`). It refuses any other platform.
- `experimental.h`: libgit2's experimental features, none.
- `egit_mbedtls_config.h`: mbedTLS's default configuration plus threading
  (`MBEDTLS_THREADING_C`, `MBEDTLS_THREADING_PTHREAD`), named by
  `-DMBEDTLS_CONFIG_FILE`.
- `libgit2_sources.exs`: the libgit2 sources, generated (§1.3).

The plugin signature (`mix mob.plugin.sign`) covers the manifest and every
file under the directory of each compiled source, but **not include
roots**, nor `{:dep, …}` sources (egit is trusted through its pin in the
app's `mix.lock`). `c_src/mob_egit_build.c` is compiled so that `c_src/`
is covered. It also fails the build if `git2_features.h` stops giving HTTPS
through each platform's backend.

Sign and verify only with both submodules checked out at their recorded
commits, with nothing untracked in them: the signer hashes a missing file
as empty, and such a signature fails in every Mob build. A correct
signature lists the manifest, the 5 files of `c_src/` and 560 files under
`vendor/`. Check it in a fresh clone with its submodules, with
`MobDev.Plugin.Verify.verify_plugin("<clone>")`.

### 1.3 After a libgit2 bump: the `mob_egit.gen_sources` task

This Mix task is in the repository only, not in the Hex package, as it needs
libgit2's whole checkout. `lib/mix/tasks/mob_egit.gen_sources.ex` runs libgit2's own CMake configure
for Android arm64 with the plugin's options (`@cmake_options` in the task,
the one place they are kept), and:

- writes `c_src/libgit2_sources.exs` from its `compile_commands.json`;
- compares CMake's `git2_features.h` with `c_src/git2_features.h` and
  lists the defines to merge by hand;
- lists libgit2's `-D` flags missing from the manifest's `:cflags`;
- with `--check`, writes nothing and fails when the source list is stale.
  `--ndk PATH` picks the NDK (default: the newest found), `--keep` keeps the
  CMake build directory.

It needs `cmake` and `ninja`. mbedTLS needs no list: the manifest takes
every `vendor/mbedtls/library/*.c`. After a bump: run it, merge what it
reports, re-sign, and rebuild on a device.

## 2. The Elixir side

egit's Elixir layer runs each repository in its own process (`Egit.Repo`),
reports network results to the caller as
`{:egit, repo, {op, :ok | :deferred | {:error, reason}}}`, and asks a hook,
`Egit.Network`, whether a network failure means "offline for now".
mob_egit provides that hook.

- **`MobEgit.Application`** starts when Mob starts the `:mob_egit` plugin
  (`Mob.Plugins.start/1`), after egit's application, egit being a
  dependency. It sets `config :egit, :network` to `MobEgit.Network` unless
  the app set one. When `/apex/com.android.conscrypt/cacerts` exists
  (Android 14 and later: the updatable CA store), it calls
  `:git.set_ssl_cert_locations(nil, dir)`; with mbedTLS that replaces the
  store compiled in (`/system/etc/security/cacerts`, the manifest's
  `cflags_android`). It is never called on iOS, whose SecureTransport uses
  the system trust store.
- **`MobEgit.Network`**: the network is available while
  `Mob.Device.foreground?/0` is true. Android cuts background apps off the
  network: with the screen locked or the app not in front, the app's UID is
  blocked (`dumpsys netpolicy`: `blocked=APP_BACKGROUND`) and every DNS
  lookup fails. egit then holds the operation (`{op, :deferred}`) and
  subscribes. `Mob.Device` sends its events to the subscribing process, so
  `subscribe/0` starts a relay that subscribes in the caller's place and
  turns `{:mob_device, :did_become_active}` into
  `{:egit_network, :available}`; egit retries one second later. The relay
  stops with `unsubscribe/0` or with its caller, and `Mob.Device` drops its
  subscription when it does.
- **`MobEgit.path/1`**: `<Mob.Storage.dir(:documents)>/git/<name>`, on a
  device `/data/user/0/<app>/files/documents/git/<name>`. Never under
  `MOB_BEAMS_DIR`: a deploy replaces it.

Without Mob (a host), the network is always available and `subscribe/0`
fails, so nothing is held.

## 3. Checked on devices

Checked on a Pixel 7, Android 17, when these files were still part of egit (the
same manifest and C sources):

- `libgit.a` (arm64) is 4.8 MB, the stripped arm64 app library 11.8 MB
  with egit, libgit2 and mbedTLS in it. `llvm-readelf --dyn-syms` shows
  `git_nif_init` once, exported; no duplicate symbols (zlib, PCRE,
  libc++).
- Local operations on a repository in the app's documents directory;
  `clone https://github.com/octocat/Hello-World.git` with the compiled-in
  store and with the APEX store (120 certificates), about 1 s each;
  `self-signed.badssl.com` and `expired.badssl.com` refused.
- With the app in the background, a clone and a fetch were `:deferred`,
  then `:ok` once the phone was woken.

Checked with mob_egit itself, on an arm64 tablet, Android 13:

- `git_nif_init` once in the app library, exported.
- A clone from GitHub over HTTPS, 2.5 s. A push to a test server over HTTPS,
  refused while the server's CA was unknown, accepted once it was set.

Compiled only: Android arm32 and x86_64.

**iOS has not been built with mob_egit.** The C sources did compile for iOS
devices and simulators when they were part of egit, but no git operation has
been checked there. Nor have credentials against a private remote, on either
system.

## 4. Risks and open items

- **The hand-merged `git2_features.h`.** A wrong define compiles and fails
  at runtime (wrong hash backend, no HTTPS). The device checks are the
  guard, and `mob_egit.gen_sources` the way to regenerate it.
- **SecureTransport is deprecated** by Apple, though still shipped and
  still libgit2's iOS backend. If it goes, iOS moves to mbedTLS with the
  Keychain roots exported at startup.
- **The Android CA store.** The APEX store exists from Android 14; older
  devices have only `/system/etc/security/cacerts`. User-added CAs are not
  readable by apps and are not supported.
- **Build time.** About 400 C files per ABI on native builds only;
  BEAM-only deploys are unaffected.
- **No self-test.** `mix mob.validate_plugin` warns that the manifest
  declares no `selftest:` module, and a later mob_dev makes it an error. A
  demo screen (clone over HTTPS, show the log) was planned too.
- **Distribution.** A `github:` dependency with `submodules: true` works. Hex
  can't carry submodules, so the package holds the vendored sources themselves,
  only the directories the build reads (`package` in `mix.exs`): 2.5 MB
  compressed, 12 MB unpacked. The signature covers the same files in both, so
  one signature serves both. `scripts/check_package.exs` checks the package, as a
  missing directory would only show in a user's build.
