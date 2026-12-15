defmodule MobEgit.Network do
  @moduledoc """
  Tells egit when the phone can use the network.

  Android cuts an app off the network when it isn't in front, or when the screen
  is locked: every DNS lookup then fails. So the network counts as available
  while the app is in the foreground (`Mob.Device.foreground?/0`).

  This module implements egit's `Egit.Network` behaviour, and
  `MobEgit.Application` sets it up. An app doesn't call it, but sees what it does
  in egit's messages. A clone, fetch, pull or push that can't reach its host while
  the app is in the background is answered

      {:egit, repo, {:fetch, :deferred}}

  and runs again once the app is active. A second message then brings its
  result. The operation waits in memory: it is lost if the system ends the app.

  ## How it follows the app

  `Mob.Device` sends its events to the process that subscribed. `subscribe/0`
  starts a process that subscribes for the caller, and turns
  `{:mob_device, :did_become_active}` into the message egit waits for,
  `{:egit_network, :available}`. It stops with `unsubscribe/0`, or when the caller
  exits.

  Without Mob, on a computer, the network is always available and `subscribe/0`
  returns an error.
  """
  @behaviour Egit.Network

  @relay {__MODULE__, :relay}
  @subscribe_timeout 5_000

  @impl Egit.Network
  def available? do
    apply(Mob.Device, :foreground?, [])
  rescue
    _ -> true
  end

  @impl Egit.Network
  def subscribe do
    case Process.get(@relay) do
      pid when is_pid(pid) ->
        if Process.alive?(pid), do: :ok, else: start_relay()

      nil ->
        start_relay()
    end
  end

  @impl Egit.Network
  def unsubscribe do
    case Process.delete(@relay) do
      pid when is_pid(pid) -> Process.exit(pid, :kill)
      nil -> :ok
    end

    :ok
  end

  defp start_relay do
    caller = self()
    ready = make_ref()
    {pid, monitor} = spawn_monitor(fn -> relay(caller, ready) end)

    receive do
      {^ready, :ok} ->
        Process.demonitor(monitor, [:flush])
        Process.put(@relay, pid)
        :ok

      {:DOWN, ^monitor, :process, ^pid, reason} ->
        {:error, reason}
    after
      @subscribe_timeout ->
        Process.exit(pid, :kill)
        Process.demonitor(monitor, [:flush])
        {:error, :timeout}
    end
  end

  defp relay(caller, ready) do
    try do
      :ok = apply(Mob.Device, :subscribe, [:app])
    catch
      # No Mob.Device (a host): start_relay/0 sees the relay go down, and
      # nothing is logged.
      kind, reason -> exit({:shutdown, {kind, reason}})
    end

    monitor = Process.monitor(caller)
    send(caller, {ready, :ok})
    relay_loop(caller, monitor)
  end

  defp relay_loop(caller, monitor) do
    receive do
      {:mob_device, :did_become_active} ->
        send(caller, {:egit_network, :available})
        relay_loop(caller, monitor)

      {:DOWN, ^monitor, :process, _, _} ->
        :ok

      _other ->
        relay_loop(caller, monitor)
    end
  end
end
