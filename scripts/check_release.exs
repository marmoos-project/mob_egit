# Checks that a tag may be released, and prints the version's changelog section,
# the text of its GitHub release:
#
#     elixir scripts/check_release.exs v0.1.0
#
# The tag has to be "v" and the version in mix.exs, and CHANGELOG.md to have a
# section for it, dated and not empty: "## [0.1.0] - 2026-12-31". It needs no
# dependency, so it runs before anything is fetched.

defmodule CheckRelease do
  def run([tag]) do
    version = version()

    if tag != "v" <> version do
      stop("the tag is #{tag}, but mix.exs has version #{version}: expected v#{version}")
    end

    "CHANGELOG.md" |> File.read!() |> section(version) |> IO.puts()
  end

  def run(_args), do: stop("usage: elixir scripts/check_release.exs v<version>")

  defp version do
    Mix.start()
    Code.compile_file("mix.exs")
    Mix.Project.config()[:version]
  end

  # From the version's heading to the next one, or to the links that end the
  # file.
  defp section(changelog, version) do
    lines = String.split(changelog, ["\r\n", "\n"])

    case Enum.drop_while(lines, &(not String.starts_with?(&1, "## [#{version}]"))) do
      [] ->
        stop("CHANGELOG.md has no section for #{version}")

      [heading | rest] ->
        check_date(heading, version)

        text =
          rest
          |> Enum.take_while(&(not (&1 =~ ~r/^(## |\[[^\]]+\]: )/)))
          |> Enum.join("\n")
          |> String.trim()

        if text == "", do: stop("CHANGELOG.md's section for #{version} is empty")
        text
    end
  end

  defp check_date(heading, version) do
    date = String.replace_prefix(heading, "## [#{version}] - ", "")

    case Date.from_iso8601(String.trim(date)) do
      {:ok, _date} -> :ok
      {:error, _} -> stop("CHANGELOG.md's section for #{version} has no date: #{heading}")
    end
  end

  @spec stop(String.t()) :: no_return()
  defp stop(message) do
    IO.puts(:stderr, "check_release: #{message}")
    System.halt(1)
  end
end

CheckRelease.run(System.argv())
