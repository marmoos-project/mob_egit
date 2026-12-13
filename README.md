# mob_egit

[egit](https://github.com/saleyn/egit) (libgit2 for Erlang and Elixir) as a
[Mob](https://hexdocs.pm/mob) plugin: libgit2 compiled into the app for
Android and iOS, with HTTPS (mbedTLS on Android, SecureTransport on iOS),
and egit's Elixir layer told when the app is cut off the network.

## Use

In a Mob app's `mix.exs`, beside egit (the same commit as mob_egit's own
`mix.lock`):

```elixir
{:mob_egit, github: "marmoos-project/mob_egit", ref: "…", submodules: true},
{:egit, github: "marmoos-project/egit", ref: "…", override: true}
```

`submodules: true` fetches the vendored libgit2 and mbedTLS, which the
signature covers: without them the build refuses the plugin as tampered
with. Then, in `mob.exs`, activate `:mob_egit` and trust its key
(`mix mob.plugin.trust mob_egit`).

Use egit through `Egit` (`Egit.clone/3`, `Egit.fetch/3`, …). A network
operation started while the app is in the background is answered
`{:egit, repo, {op, :deferred}}`, and runs again when the app becomes
active. `MobEgit.path/1` says where to keep a repository.

## Develop

    mix deps.get
    mix test

The tests run on a host, against stand-ins for `Mob.Device` and
`Mob.Storage`; the ones through `Egit.Repo` need egit's host NIF, which egit
builds in the test build against the system libgit2 (`libgit2-dev`,
`pkg-config`).

After changing the manifest, `c_src/` or a submodule, re-sign:
`MIX_ENV=dev mix mob.plugin.sign`, with both submodules checked out. See
[docs/design.md](docs/design.md) for the build, what the signature covers,
and `mix mob_egit.gen_sources`.

## License

The vendored libgit2 is GPLv2 with a linking exception, mbedTLS Apache-2.0;
egit itself is Apache-2.0.
