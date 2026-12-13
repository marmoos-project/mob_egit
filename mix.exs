defmodule MobEgit.MixProject do
  use Mix.Project

  # egit as a Mob plugin: mob_dev cross-compiles egit's NIF (c_src/git.cpp,
  # from the egit dependency) with the vendored libgit2 and mbedTLS into one
  # static archive per target (priv/mob_plugin.exs), and MobEgit plugs Mob
  # into egit's Elixir layer. See docs/design.md.
  def project do
    [
      app: :mob_egit,
      version: "0.1.0",
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      deps: deps(),
      description: "egit (libgit2) as a Mob plugin, for Android and iOS"
    ]
  end

  def application do
    [
      mod: {MobEgit.Application, []},
      extra_applications: [:logger]
    ]
  end

  # Stand-ins for Mob.Device and Mob.Storage, for the tests only.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      # The marmoos-project fork of saleyn/egit, until upstream releases its
      # NIF work and Elixir layer: the manifest compiles its c_src/git.cpp,
      # and MobEgit implements its Egit.Network. An app depending on both
      # overrides egit with the same commit.
      {:egit, github: "marmoos-project/egit", ref: "74480c9"},
      # mix mob.validate_plugin / mob.plugin.sign. Dev-only: never part of
      # an app's dependency tree.
      {:mob_dev, "~> 0.7.16", only: :dev, runtime: false}
    ]
  end
end
