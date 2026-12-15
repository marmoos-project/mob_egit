# Contributing

Bug reports, questions and pull requests are welcome, on
[GitHub](https://github.com/marmoos-project/mob_egit/issues).

A bug in a git operation itself, one that also happens on a computer, belongs to
[egit](https://github.com/saleyn/egit/issues).

## Reporting a bug

Give the commit or version of mob_egit, the versions of Mob and mob_dev, the
device and its system version, the call, and what you got. For a build that
fails, the compiler's first error helps most.

## Running the tests

The tests run on your computer, without a device and without the submodules. You
need Elixir 1.20, the `git` command, and what egit needs to compile: a C++20
compiler, `make`, `pkg-config` and libgit2's headers (`libgit2-dev` on Debian and
Ubuntu).

```console
$ mix deps.get
$ mix test
```

Stand-ins replace Mob's modules (`test/support/mob_fakes.ex`). CI runs these, and
they all have to pass:

```console
$ mix format --check-formatted
$ mix compile --warnings-as-errors
$ mix test
$ MIX_ENV=dev mix docs --warnings-as-errors
```

With the submodules (see below), CI also builds the Hex package and checks it.
Run this after a change to `package` in `mix.exs`, to the manifest or to a
submodule:

```console
$ MIX_ENV=dev mix run --no-start scripts/check_package.exs
```

## Changing the native build

`priv/mob_plugin.exs`, `c_src/` and the libraries in `vendor/` are what an app
compiles. The libraries are git submodules:

```console
$ git submodule update --init
```

To try a change, depend on your checkout from a Mob app, with
`path: "../mob_egit"`. Your change makes the signature invalid, and Mob refuses a
plugin whose signature is invalid. It accepts one without a signature, if the app
says so: delete `priv/mob_plugin.sig` while you work, and add this to the app's
`mob.exs`:

```elixir
config :mob, :acknowledge_unsafe_plugins, [:mob_egit]
```

**Before you commit, put the file back** (`git restore priv/mob_plugin.sig`), and
don't sign the plugin with a key of your own. Apps trust one key, which a
maintainer holds and signs your change with when merging it. Say in the pull
request which targets you built, and on which device you ran it.

[docs/design.md](docs/design.md) explains the choices, and what to do after
moving libgit2 to a new version.

## Proposing a change

- For anything larger than a fix, open an issue first, so that we agree on what
  it should do before you write it.
- One subject per pull request, with its tests, on a branch from `master`.
- Documentation is part of the change: the `@doc` or `@moduledoc`, and a line
  under `Unreleased` in `CHANGELOG.md` when users can see the difference.
- A library added to the build, or moved to a new version, is also a change to
  `NOTICE.md`.

By contributing, you agree that your work is under the project's licence,
[Apache-2.0](LICENSE).
