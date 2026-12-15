# Publishing mob_egit on Hex

**State:** proposed. How this repository becomes a package that a
[Mob](https://hexdocs.pm/mob) app installs from Hex. Once done, what lasts is
in the README, [design.md](design.md) and `RELEASING.md`, and this file is
removed.

## 1. What is published

- Package and application `mob_egit` (the name is free on Hex), first version
  **0.1.0**: no version has been tagged yet.
- **egit from Hex.** Hex refuses git dependencies, so the publication waits
  for an [egit](https://github.com/saleyn/egit) release with the process
  layer and its network hook (saleyn/egit#21). `MobEgit.Network` then
  implements egit's `git_network` behaviour (`available/0`, `await/0`) in
  place of `Egit.Network`.
- **No submodules for users.** Hex can't carry them, so the package holds the
  vendored sources themselves, and `submodules: true` goes from the README.
  The repository keeps its submodules.

## 2. The vendored sources

The checkouts are 118 MB; the package needs only what the manifest compiles
and includes:

| From | Directories |
|---|---|
| `vendor/libgit2` | `include`, `src/libgit2`, `src/util`, `deps/llhttp`, `deps/xdiff`, `COPYING`, `AUTHORS` |
| `vendor/mbedtls` | `include`, `library`, `LICENSE` |

Tried, with these directories (`AUTHORS` not yet included) and a placeholder
egit version:

- `mix hex.build` makes a 2.6 MB package, 14 MB unpacked. Hex's limits are
  8 MB and 64 MB.
- **The signature holds**: unpacked, the package has the same 566 signed
  files, and `MobDev.Plugin.Verify.verify_plugin/1` answers `:ok`. A user
  trusts the same key.
- The manifest's 288 vendored and own C sources pass the NDK compiler's syntax
  check (arm64) from the trimmed package alone. A full build in an app is
  still to be done (29.13).

`package[:files]` lists these paths. A directory missing from the list would
only show in a user's build, so CI checks the package, not the checkout (§5).

## 3. Licences

- `licenses: ["Apache-2.0", "GPL-2.0-only"]`. Hex doesn't recognise the form
  `GPL-2.0-only WITH GCC-exception-2.0`, so the exception is stated in words.
- `NOTICE.md`, in the package and the docs: mob_egit is Apache-2.0; libgit2 is
  GPL-2.0 with an exception that allows linking it into any program, with
  its bundled parts (xdiff, llhttp, SHA1DC…) under their own licences; mbedTLS
  is used under Apache-2.0. Versions and upstream links. It also says what an
  app that ships them has to reproduce.
- README's "License" points to it.

## 4. README, docs and changelog

- **README**: what it gives a Mob app, installation in three steps (the
  dependency, `mob.exs`, trusting the key, with the key's fingerprint), one
  example that clones a repository and shows `:deferred` when the app is in the
  background, the supported targets. **iOS has not been built yet**: the
  README says so until it has.
- **HexDocs**: `ex_doc` in `:dev`, `main: "readme"`, `source_ref` on the tag;
  extras: README, `design.md` as "How it is built", `NOTICE.md`, the
  changelog. `mix docs --warnings-as-errors` in CI.
- **`design.md`** is kept for contributors, without references to private
  projects; its device results stay, as "checked on a Pixel 7, Android 17".
- **`CHANGELOG.md`** is created in the
  [Keep a Changelog](https://keepachangelog.com) layout, with `Unreleased` and
  then 0.1.0: what the plugin provides, the libgit2 and mbedTLS versions, the
  targets. Each later bump of either library is named there: users watch it
  for security fixes.

## 5. Releasing

`RELEASING.md`: set the version, date the changelog, re-sign if the manifest,
`c_src/` or a submodule changed (with both submodules checked out), then tag
`v<version>`, never moved.

`.github/workflows/release.yml`, on a tag `v*`:

1. **check**: the tag equals `mix.exs`'s version and the changelog has a dated
   section; the CI job; then the package job below.
2. **publish**: `mix hex.publish --yes` with Hex's
   [Workload Identity](https://hex.pm/docs/workload-identity)
   (`id-token: write`, environment `hex`, no stored key), **with submodules
   checked out**. Skipped when the version is already on Hex, as for the
   first one, which Hex requires to be published by hand.
3. **release**: a GitHub release with the changelog section.

Hex stages what CI publishes until a maintainer approves it, within 7 days.

The **package job** also runs on `master` and pull requests: submodules
checked out, `mix hex.build --unpack`, then on the result: the signature
verifies, every source and include directory of the manifest exists, and the
compressed size is under 8 MB. The signing key never reaches CI.

Until egit is on Hex, `mix hex.build` refuses the git dependency. The job then
builds with a placeholder egit version, set by an environment variable that
29.12 removes.

## 6. Tasks

- **29.9** — The repository reads as a public project: README, `CHANGELOG.md`,
  `NOTICE.md`, `CONTRIBUTING.md`, `RELEASING.md`; `design.md` and `CLAUDE.md`
  without private references; `.claude/` no longer tracked. Requires: none.
- **29.10** — `mix docs` builds HexDocs without a warning, and the package holds
  the vendored sources it compiles, checked in CI (§2, §5). Requires: 29.9.
- **29.11** — A tag runs the release workflow of §5. Requires: 29.10.
- **29.12** — mob_egit runs on egit from Hex, its network hook on
  `git_network`. Requires: 29.11; needs an egit release on Hex.
- **29.13** — 0.1.0 is on Hex with its docs, published by hand after a Mob app
  installed the package and cloned over HTTPS on a device. Requires: 29.12.

## 7. Open

- **Plugin validation.** `mix mob.validate_plugin` warns that the plugin has no
  self-test, and says this will become an error. To add before 0.1.0 if it
  has by then.
- **The README's example** depends on what egit's Hex release exposes: the
  Erlang `:git_repo` for sure, the Elixir `Git` only if its package includes
  it.
