# Builds the Hex package and checks it, rather than the checkout: a path
# missing from package[:files] in mix.exs would only show in a user's build.
#
#     MIX_ENV=dev mix run --no-start scripts/check_package.exs
#
# Needs both submodules (git submodule update --init). It leaves the unpacked
# package in tmp/package.

defmodule CheckPackage do
  alias MobDev.Plugin.{Manifest, Verify}

  # Hex's limits, in bytes: compressed, and unpacked.
  @max_compressed 8 * 1024 * 1024
  @max_unpacked 64 * 1024 * 1024

  # What NOTICE.md sends the reader to.
  @licences ~w(LICENSE NOTICE.md vendor/libgit2/COPYING vendor/libgit2/AUTHORS
               vendor/mbedtls/LICENSE)

  def run do
    root = File.cwd!()
    dir = Path.join(root, "tmp/package")
    tarball = dir <> ".tar"

    File.rm_rf!(dir)
    File.mkdir_p!(Path.dirname(dir))
    hex_build!(["--output", tarball])
    hex_build!(["--unpack", "--output", dir])

    case Verify.verify_plugin(dir) do
      :ok -> ok("the signature verifies")
      {:error, reason} -> failed("the signature doesn't verify: #{inspect(reason)}")
    end

    # The checkout's manifest, not the package's: it lists mbedTLS's sources
    # with a wildcard, which finds nothing to miss where they are missing.
    {:ok, manifest} = Manifest.load(root)
    check_paths(root, dir, manifest)
    missing(dir, @licences, &File.regular?/1, "licence files")
    check_size("compressed", File.stat!(tarball).size, @max_compressed)
    check_size("unpacked", unpacked_size(dir), @max_unpacked)

    if Process.get(:failed), do: Mix.raise("the package is not fit to publish")
  end

  # Only this build gets the placeholder egit (mix.exs).
  defp hex_build!(args) do
    env = [{"MOB_EGIT_PACKAGE_CHECK", "1"}]

    case System.cmd("mix", ["hex.build" | args], env: env, stderr_to_stdout: true) do
      {_output, 0} -> :ok
      {output, status} -> Mix.raise("mix hex.build failed (exit #{status}):\n#{output}")
    end
  end

  defp check_paths(root, dir, %{nifs: nifs}) do
    sources = for nif <- nifs, path <- nif.sources, is_binary(path), do: path
    includes = for nif <- nifs, path <- nif.includes, is_binary(path), do: path

    missing(dir, sources, &File.regular?/1, "sources")
    missing(dir, includes, &File.dir?/1, "include directories")

    # The signature covers no include directory: compare their files with the
    # checkout's.
    files =
      for include <- includes,
          path <- Path.wildcard(Path.join([root, include, "**"])),
          File.regular?(path),
          do: Path.relative_to(path, root)

    missing(dir, files, &File.regular?/1, "files of the include directories")
  end

  defp missing(_dir, [], _exists?, what), do: failed("no #{what}")

  defp missing(dir, paths, exists?, what) do
    case Enum.reject(paths, &exists?.(Path.join(dir, &1))) do
      [] ->
        ok("#{length(paths)} #{what}")

      missing ->
        failed(
          "#{length(missing)} of #{length(paths)} #{what} missing, such as " <>
            Enum.join(Enum.take(missing, 3), ", ")
        )
    end
  end

  defp check_size(what, size, max) do
    message = "#{what}: #{mb(size)} MB, for a limit of #{mb(max)} MB"
    if size < max, do: ok(message), else: failed(message)
  end

  defp unpacked_size(dir) do
    for path <- Path.wildcard(Path.join(dir, "**"), match_dot: true),
        %{type: :regular, size: size} <- [File.stat!(path)],
        reduce: 0,
        do: (total -> total + size)
  end

  defp mb(size), do: Float.round(size / 1024 / 1024, 1)

  defp ok(message), do: Mix.shell().info([:green, "ok      ", :reset, message])

  defp failed(message) do
    Process.put(:failed, true)
    Mix.shell().error([:red, "FAILED  ", :reset, message])
  end
end

CheckPackage.run()
