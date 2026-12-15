defmodule MobEgit.Application do
  @moduledoc """
  Connects egit to Mob when the app starts.

  Mob starts it with the `:mob_egit` plugin, after egit itself. There is nothing
  to call. It does two things:

  - It sets `MobEgit.Network` as egit's network hook. An app that has its own
    keeps it, if its configuration names it:

        config :egit, network: MyApp.Network

  - On Android 14 and later, it has libgit2 check certificates against the CA
    store that the system updates (`/apex/com.android.conscrypt/cacerts`), and no
    longer against the one that came with the device
    (`/system/etc/security/cacerts`). If that fails, it logs a warning and the
    second one stays.
  """
  # Supervises nothing.
  use Application

  require Logger

  # Android 14+ keeps the system CA store in an updatable APEX module; the
  # path libgit2 is built with (/system/etc/security/cacerts, see
  # priv/mob_plugin.exs) can lag behind it.
  @apex_cacerts "/apex/com.android.conscrypt/cacerts"

  @impl Application
  def start(_type, _args) do
    # An app that configured its own hook keeps it.
    if Application.get_env(:egit, :network) == nil do
      Application.put_env(:egit, :network, MobEgit.Network)
    end

    use_apex_cacerts()
    Supervisor.start_link([], strategy: :one_for_one, name: MobEgit.Supervisor)
  end

  defp use_apex_cacerts do
    if File.dir?(@apex_cacerts) do
      try do
        :ok = :git.set_ssl_cert_locations(nil, @apex_cacerts)
      catch
        # No NIF (host build): nothing to configure.
        :error, {:not_loaded, _} ->
          :ok

        kind, reason ->
          Logger.warning(
            "[mob_egit] keeping the built-in CA store, #{@apex_cacerts} failed: " <>
              Exception.format_banner(kind, reason)
          )
      end
    end

    :ok
  end
end
