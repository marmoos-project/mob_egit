# Releasing

For maintainers.

## Rules

- A version is an annotated tag, `v<version>`, on a commit of `master` whose CI
  passed. It equals `version:` in `mix.exs`, and `CHANGELOG.md` has a dated
  section for it.
- **A pushed tag is never moved or deleted.** A fix is a new version.
- SemVer, in its 0.x form. The minor version moves when users have to adapt to a
  change, the patch version for additions, fixes and new versions of libgit2 or
  mbedTLS.
- The signing key stays the same: an app refuses a plugin signed with another
  one until its developer trusts it again. The key never reaches CI.

## Signing

Sign again when `priv/mob_plugin.exs`, `c_src/` or a submodule changed. The
signer hashes a missing file as empty, so both submodules have to be at their
recorded commits, with nothing untracked in them:

```console
$ git submodule update --init
$ git submodule foreach git status --short
$ MIX_ENV=dev mix mob.plugin.sign
```

It reads the key from `~/.mob/keys/mob_egit.priv`. Commit `priv/mob_plugin.sig`,
then check it in a fresh clone with its submodules:

```console
$ MIX_ENV=dev mix run --no-start -e 'IO.inspect(MobDev.Plugin.Verify.verify_plugin("<clone>"))'
:ok
```

## Steps

1. If libgit2 or mbedTLS moved: [docs/design.md](docs/design.md) §1.3, then the
   versions in `NOTICE.md` and `CHANGELOG.md`, and the licences of what is now
   compiled.
2. If egit moved: its `ref:` in `mix.exs`, `mix deps.update egit`, the tests.
3. Sign, if needed. Build a Mob app with the result, and clone over HTTPS on a
   device.
4. Set `version:` in `mix.exs`, and the commit or version in the README's
   installation.
5. In `CHANGELOG.md`, rename `Unreleased` to the version and its date, open a new
   `Unreleased`, and update the links at the end.
6. Commit, push to `master`, and wait for CI. Its package job checks what Hex
   would receive: the signature, the files, the licences and the size.
7. `git tag -a v<version> -m "mob_egit <version>"`, then
   `git push origin v<version>`.
