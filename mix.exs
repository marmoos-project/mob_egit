defmodule MobEgit.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/marmoos-project/mob_egit"

  # egit as a Mob plugin: mob_dev cross-compiles egit's NIF (c_src/git.cpp,
  # from the egit dependency) with the vendored libgit2 and mbedTLS into one
  # static archive per target (priv/mob_plugin.exs), and MobEgit plugs Mob
  # into egit's Elixir layer. See docs/design.md.
  def project do
    [
      app: :mob_egit,
      version: @version,
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      deps: deps(),
      name: "mob_egit",
      description:
        "Git repositories in a Mob app: libgit2, through egit, compiled in as a Mob plugin",
      source_url: @source_url,
      package: package(),
      docs: docs()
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
      egit(System.get_env("MOB_EGIT_PACKAGE_CHECK")),
      # mix mob.validate_plugin / mob.plugin.sign. Dev-only: never part of
      # an app's dependency tree.
      {:mob_dev, "~> 0.7.16", only: :dev, runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false}
    ]
  end

  # A fork of saleyn/egit, until upstream releases its NIF work and Elixir
  # layer: the manifest compiles its c_src/git.cpp, and MobEgit implements its
  # Egit.Network. An app depending on both uses the same commit.
  defp egit(nil), do: {:egit, github: "marmoos-project/egit", ref: "74480c9"}

  # Hex refuses a package with a git dependency. scripts/check_package.exs
  # sets MOB_EGIT_PACKAGE_CHECK to build one all the same, with a version that
  # doesn't exist: never set it for anything else.
  defp egit(_package_check), do: {:egit, "~> 999.0"}

  # Hex can't carry submodules, so the package holds what the manifest compiles
  # and includes from them. scripts/check_package.exs checks the result.
  # Left out: lib/mix, whose task needs libgit2's whole checkout.
  defp package do
    [
      # libgit2 is GPL-2.0-only with a linking exception, for which Hex has no
      # identifier: NOTICE.md gives it.
      licenses: ["Apache-2.0", "GPL-2.0-only"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => @source_url <> "/blob/master/CHANGELOG.md",
        "Licences of the bundled libraries" => @source_url <> "/blob/master/NOTICE.md"
      },
      files: ~w(
        lib/mob_egit.ex
        lib/mob_egit
        c_src
        priv/mob_plugin.exs
        priv/mob_plugin.pub
        priv/mob_plugin.sig
        vendor/libgit2/include
        vendor/libgit2/src/libgit2
        vendor/libgit2/src/util
        vendor/libgit2/deps/llhttp
        vendor/libgit2/deps/xdiff
        vendor/libgit2/COPYING
        vendor/libgit2/AUTHORS
        vendor/mbedtls/include
        vendor/mbedtls/library
        vendor/mbedtls/LICENSE
        docs/design.md
        .formatter.exs
        mix.exs
        README.md
        CHANGELOG.md
        NOTICE.md
        LICENSE
      )
    ]
  end

  defp docs do
    [
      main: "readme",
      source_ref: "v#{@version}",
      extras: [
        "README.md",
        {"docs/design.md", title: "How it is built"},
        "NOTICE.md",
        "CHANGELOG.md",
        "LICENSE"
      ],
      # ex_doc would link them to egit's page on HexDocs, which has no Elixir
      # module.
      skip_code_autolink_to: &String.starts_with?(&1, "Egit"),
      # A maintainer's task, not in the package.
      filter_modules: fn module, _metadata -> module != Mix.Tasks.MobEgit.GenSources end
    ]
  end
end
