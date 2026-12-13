# mob_egit

egit as a Mob plugin: the device build of egit's NIF (libgit2 and mbedTLS
vendored, `priv/mob_plugin.exs`) and the Mob side of egit's Elixir layer
(`MobEgit.Network`, `MobEgit.Application`, `MobEgit.path/1`). The design
is [docs/design.md](docs/design.md); workstream 28's plan is marmoos_doc's
`plans/egit-upstream.md`, and its skill `egit-upstream`.

- egit is a dependency, the marmoos-project fork by commit
  (`../egit`, branch `mob`), until upstream releases. A change to egit's
  NIF is made there, then the pin here moves.
- **Re-sign after any change to the manifest, `c_src/` or a submodule**
  (`MIX_ENV=dev mix mob.plugin.sign`, key `~/.mob/keys/mob_egit.priv`, the
  one marmoos_app trusts), and only with both submodules checked out at
  their recorded commits and nothing untracked in them: the signer hashes a
  missing file as empty. Check the coverage and verify in a fresh clone
  (docs/design.md §1.2).
- Never put build output or editor files in `c_src/` or `vendor/`: the
  signature covers every file there.
- Mob is reached through `apply/3`, never called directly: mob_egit has no
  Mob dependency. The tests define stand-ins in `test/support/mob_fakes.ex`.
- The branch is `master`. Fetching from GitHub over HTTPS can fail from the
  dev machine; `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=url.git@github.com:.insteadOf
  GIT_CONFIG_VALUE_0=https://github.com/ mix deps.get` goes over SSH.
