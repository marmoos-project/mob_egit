defmodule MobEgit do
  @moduledoc """
  Git repositories on the device, for a [Mob](https://hexdocs.pm/mob) app.

  mob_egit is a Mob plugin: it compiles libgit2 into the app, and tells egit,
  the binding to it, when the phone can use the network. The git operations
  are egit's own: `Egit.clone/3`, `Egit.commit/2`, `Egit.push/4`... See the
  [README](README.md) for the installation and an example.

  An app calls one function of this package, `path/1`. The rest works by itself
  once the plugin is activated:

  - `MobEgit.Application` sets the network hook and the CA store when Mob starts
    the plugin.
  - `MobEgit.Network` is that hook. It holds the network operations that fail
    while the app is in the background, and has them run again when the app is
    active.

  It compiles and runs without Mob too, in tests on a computer for instance: the
  network is then always available, and `path/1` raises.
  """

  @doc """
  Where to keep a repository named `name`: `git/<name>`, in the app's documents
  directory (`Mob.Storage.dir(:documents)`).

      {:ok, repo} = Egit.init(MobEgit.path("notes"))

  Files there last until the app is uninstalled. Don't keep a repository in the
  directory of the app's code (`MOB_BEAMS_DIR`): a deploy replaces it.

  Raises an `ArgumentError` without Mob, on a computer: give egit a full path
  there.
  """
  @spec path(String.t()) :: Path.t()
  def path(name) do
    documents =
      try do
        apply(Mob.Storage, :dir, [:documents])
      rescue
        UndefinedFunctionError ->
          raise ArgumentError, "MobEgit.path/1 needs Mob.Storage; give a full path instead"
      end

    Path.join([documents, "git", name])
  end
end
