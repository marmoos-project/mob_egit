# mob_egit

Git repositories in a [Mob](https://hexdocs.pm/mob) app: clone, commit, fetch
and push from the phone itself, over HTTPS.

mob_egit is a Mob plugin. It compiles [libgit2](https://libgit2.org) into your
app, through [egit](https://github.com/saleyn/egit), its Erlang and Elixir
binding. There is nothing to install on the device, and no `git` command is
needed. It also takes care of what a phone changes:

- **The network goes away in the background.** Android cuts off an app that
  isn't in front. A network operation that fails for that reason waits, and
  runs again when the app is back.
- **Certificates** are checked against the system's CA store, the updatable one
  on Android 14 and later.
- **Repositories need a place that lasts.** `MobEgit.path/1` gives one in the
  app's documents directory.

## Installation

It isn't on Hex yet: depend on a commit.

1. Add the dependency to `mix.exs`, then run `mix deps.get`. egit comes with it.

   ```elixir
   {:mob_egit, github: "marmoos-project/mob_egit", ref: "67c7318", submodules: true}
   ```

   `submodules: true` fetches the sources of libgit2 and mbedTLS, about 450 MB
   on disk. Without them the plugin's signature doesn't verify, and Mob
   refuses to build it.

2. Activate the plugin in `mob.exs`, beside those you already have:

   ```elixir
   config :mob, :plugins, [:mob_egit]
   ```

3. Trust its key with `mix mob.plugin.trust mob_egit`. Check that the
   fingerprint it shows is this one:

   ```text
   ed25519:WqGktxmbFzk4MvNFFDFHQ2xGoQghWeTQ0n7dTvZPJcg=
   ```

Then rebuild the native app: `mix mob.deploy --native`.

## Example

A screen that clones a repository the first time, and opens it afterwards:

```elixir
defmodule MyApp.NotesScreen do
  use Mob.Screen

  @url "https://github.com/octocat/Hello-World.git"

  def mount(_params, _session, socket) do
    path = MobEgit.path("hello")

    status =
      case Egit.open(path) do
        {:ok, _repo} ->
          "Ready"

        {:error, _reason} ->
          {:ok, _repo} = Egit.clone(@url, path)
          "Cloning…"
      end

    {:ok, Mob.Socket.assign(socket, :status, status)}
  end

  def render(assigns) do
    ~MOB"""
    <Column padding={:space_md}>
      <Text text={assigns.status} />
    </Column>
    """
  end

  def handle_info({:egit, _repo, {:clone, result}}, socket) do
    status =
      case result do
        :ok -> "Ready"
        # The app is in the background. The clone runs again when it is back,
        # and a second message brings its result.
        :deferred -> "Waiting for the network"
        {:error, reason} -> "Failed: #{inspect(reason)}"
      end

    {:noreply, Mob.Socket.assign(socket, :status, status)}
  end
end
```

`Egit.clone/3` returns at once, and its result arrives as a message. So do those
of `Egit.fetch/3`, `Egit.pull/3` and `Egit.push/4`. Local operations, such as
`Egit.add/2` and `Egit.commit/2`, return their result. The documentation of the
`Egit` module covers credentials, progress and errors.

## Supported targets

| Target | State |
|---|---|
| Android arm64 | Works: clone, fetch and push over HTTPS checked, on an Android 13 tablet and an Android 17 phone |
| Android arm32, x86_64 | Compiles, not run on a device |
| iOS | **Not built yet.** The manifest is ready for it, but no git operation has run on iOS |

Mob builds for Android 9 (API 28) and iOS 17 or later. SSH remotes are not
supported.

On your computer, `MobEgit.path/1` raises, as it needs a device: give `Egit` a
full path there. egit builds its library for your computer in `MIX_ENV=test`
only, against the system's libgit2 (`libgit2-dev` and `pkg-config` on Debian and
Ubuntu). Set `EGIT_HOST_NIF=0` to skip that, or `1` to build it in every
environment.

## More

- [CHANGELOG.md](CHANGELOG.md): what each version changes, with the versions of
  libgit2 and mbedTLS it contains.
- [docs/design.md](docs/design.md): how it is built.
- [CONTRIBUTING.md](https://github.com/marmoos-project/mob_egit/blob/master/CONTRIBUTING.md):
  running the tests, proposing a change.

## License

mob_egit is under [Apache-2.0](LICENSE). The libraries compiled into your app
have their own licences, libgit2's being GPL-2.0 with an exception for linking.
[NOTICE.md](NOTICE.md) lists them, with what your app has to reproduce.
