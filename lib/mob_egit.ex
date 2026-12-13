defmodule MobEgit do
  @moduledoc """
  egit on Mob: libgit2 compiled into the app for Android and iOS, and egit's
  Elixir layer (`Egit`) told when the app can use the network.

  - `MobEgit.Application` starts when Mob starts the `:mob_egit` plugin. It
    sets `MobEgit.Network` as egit's network hook (`Egit.Network`) and, on
    Android 14 and later, points libgit2 at the updatable CA store.
  - `MobEgit.Network` holds network operations while the app is in the
    background (Android cuts background apps off the network), and runs
    them again when the app becomes active.
  - `path/1` says where a repository lives on the device.

  Mob is reached through `apply/3`: mob_egit compiles and runs without Mob
  (on a host, the network is always available), and ties itself to no Mob
  version.
  """

  @doc """
  Where to keep a repository named `name`: `<documents>/git/<name>`, the
  documents directory being `Mob.Storage.dir(:documents)`. Never put one
  under `MOB_BEAMS_DIR`: a deploy replaces it.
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
