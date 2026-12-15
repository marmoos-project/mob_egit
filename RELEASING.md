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
8. The tag starts the [release workflow](.github/workflows/release.yml): it
   checks the tag and the changelog, runs CI, publishes the package and its docs
   on Hex, and writes the GitHub release from the changelog. Follow it with
   `gh run watch`.
9. **Approve the version on hex.pm within 7 days**: Hex holds what CI publishes
   until a maintainer does, under "Staged releases" in the dashboard. After 7
   days it expires. Nobody can install the version before, though its GitHub
   release is already there.

To check a tag before pushing it, and read the text of its release:

```console
$ elixir scripts/check_release.exs v<version>
```

A run that failed can be started again: a version already on Hex isn't published
twice.

## The first version

Hex wants it published by hand, and **before the tag is pushed**: the workflow
then finds it on Hex, and only writes the GitHub release.

1. Steps 1 to 6 above.
2. In a fresh clone of `master`, with its submodules, so that nothing else gets
   into the package:

   ```console
   $ git clone --recurse-submodules --shallow-submodules https://github.com/marmoos-project/mob_egit
   $ cd mob_egit
   $ mix deps.get
   $ MIX_ENV=dev mix run --no-start scripts/check_package.exs
   $ mix hex.publish
   ```

3. Let the workflow publish the next ones. On hex.pm, in the package's settings,
   add a workload identity: owner `marmoos-project`, repository `mob_egit`,
   workflow `release.yml`, environment `hex`. It takes an owner of the package,
   with two-factor authentication.
4. On GitHub, in the repository's settings, create the environment `hex`, and
   allow it for tags `v*` only.
5. Tag, as in step 7 above.

No key is stored on GitHub, and none should be: with a `HEX_API_KEY` the workflow
would publish under that key instead.

## A bad version

- **Not approved yet**: reject it on hex.pm.
- **On Hex for less than an hour** (24 hours for the very first version):
  `mix hex.publish --revert <version>` takes it away.
- **Later**: it stays, as apps may depend on it. Warn those who install it with
  `mix hex.retire mob_egit <version> <reason> --message "<what to use>"`, the
  reason being `security`, `invalid`, `deprecated`, `renamed` or `other`.

Either way, the fix is a new version, with a new tag.
