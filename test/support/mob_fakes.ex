defmodule Mob.Device do
  @moduledoc false
  # Stands in for Mob's Mob.Device in the tests: the calls MobEgit.Network
  # makes, with the behaviour it relies on (events sent to the subscribing
  # process, subscribers monitored and dropped when they exit).
  #
  # foreground?/0 raises until set_foreground/1 is called, as the real one
  # does without its NIF; subscribe/1 exits until start/0, as the real one
  # does without its process.
  use GenServer

  def start, do: GenServer.start(__MODULE__, %{}, name: __MODULE__)
  def stop, do: GenServer.stop(__MODULE__)

  def set_foreground(value), do: :persistent_term.put({__MODULE__, :foreground}, value)
  def clear_foreground, do: :persistent_term.erase({__MODULE__, :foreground})
  def foreground?, do: :persistent_term.get({__MODULE__, :foreground})

  def subscribe(categories), do: GenServer.call(__MODULE__, {:subscribe, self(), categories})
  def unsubscribe, do: GenServer.call(__MODULE__, {:unsubscribe, self()})

  @doc "The app came back to the foreground."
  def become_active, do: GenServer.call(__MODULE__, :become_active)

  def subscribers, do: GenServer.call(__MODULE__, :subscribers)

  @impl true
  def init(state), do: {:ok, state}

  @impl true
  def handle_call({:subscribe, pid, categories}, _from, state) do
    ref = state[pid] && elem(state[pid], 1)
    ref = ref || Process.monitor(pid)
    {:reply, :ok, Map.put(state, pid, {List.wrap(categories), ref})}
  end

  def handle_call({:unsubscribe, pid}, _from, state) do
    {:reply, :ok, drop(state, pid)}
  end

  def handle_call(:become_active, _from, state) do
    for {pid, {categories, _ref}} <- state, :app in categories do
      send(pid, {:mob_device, :did_become_active})
    end

    {:reply, :ok, state}
  end

  def handle_call(:subscribers, _from, state), do: {:reply, Map.keys(state), state}

  @impl true
  def handle_info({:DOWN, _ref, :process, pid, _}, state), do: {:noreply, drop(state, pid)}

  defp drop(state, pid) do
    case Map.pop(state, pid) do
      {{_, ref}, state} ->
        Process.demonitor(ref, [:flush])
        state

      {nil, state} ->
        state
    end
  end
end

defmodule Mob.Storage do
  @moduledoc false
  # Stands in for Mob's Mob.Storage in the tests.
  def dir(:documents), do: :persistent_term.get({__MODULE__, :documents})
end
