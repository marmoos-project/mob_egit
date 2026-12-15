# mob_egit

egit as a Mob plugin: the device build of egit's NIF (libgit2 and mbedTLS
vendored, `priv/mob_plugin.exs`) and the Mob side of egit's Elixir layer
(`MobEgit.Network`, `MobEgit.Application`, `MobEgit.path/1`). The design
is [docs/design.md](docs/design.md).

- egit is a dependency, a fork of saleyn/egit by commit, until upstream
  releases. A change to egit's NIF is made there, then the pin here moves.
- **Re-sign after any change to the manifest, `c_src/` or a submodule**
  (`MIX_ENV=dev mix mob.plugin.sign`, see [RELEASING.md](RELEASING.md)), and
  only with both submodules checked out at their recorded commits and nothing
  untracked in them: the signer hashes a missing file as empty. Check the
  coverage and verify in a fresh clone (docs/design.md §1.2).
- Never put build output or editor files in `c_src/` or `vendor/`: the
  signature covers every file there.
- A library added to or removed from the build, or moved to a new version, is
  also a change to [NOTICE.md](NOTICE.md) and the changelog.
- Mob is reached through `apply/3`, never called directly: mob_egit has no
  Mob dependency. The tests define stand-ins in `test/support/mob_fakes.ex`.
- This repository is public: no private project, task number or machine in
  what is committed.
- The branch is `master`.
