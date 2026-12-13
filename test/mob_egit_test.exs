defmodule MobEgitTest do
  # Mob.Device is a named process and the hook is application environment.
  use ExUnit.Case, async: false

  setup do
    on_exit(fn ->
      Mob.Device.clear_foreground()
      if Process.whereis(Mob.Device), do: Mob.Device.stop()
    end)
  end

  defp start_device(foreground?) do
    {:ok, _} = Mob.Device.start()
    Mob.Device.set_foreground(foreground?)
  end

  describe "MobEgit.Application" do
    test "sets MobEgit.Network as egit's network hook" do
      assert Application.get_env(:egit, :network) == MobEgit.Network
    end
  end

  describe "MobEgit.path/1" do
    test "is under the documents directory" do
      :persistent_term.put({Mob.Storage, :documents}, "/data/docs")
      assert MobEgit.path("logbook") == "/data/docs/git/logbook"
    end
  end

  describe "MobEgit.Network without Mob running" do
    test "the network is available and subscribe fails" do
      assert MobEgit.Network.available?()
      assert {:error, _} = MobEgit.Network.subscribe()
      assert :ok = MobEgit.Network.unsubscribe()
    end
  end

  describe "MobEgit.Network" do
    test "follows the foreground" do
      start_device(false)
      refute MobEgit.Network.available?()
      Mob.Device.set_foreground(true)
      assert MobEgit.Network.available?()
    end

    test "relays :did_become_active as {:egit_network, :available}" do
      start_device(false)
      assert :ok = MobEgit.Network.subscribe()
      # Subscribing again keeps the one relay.
      assert :ok = MobEgit.Network.subscribe()
      assert [relay] = Mob.Device.subscribers()
      refute relay == self()

      :ok = Mob.Device.become_active()
      assert_receive {:egit_network, :available}

      :ok = MobEgit.Network.unsubscribe()
      refute Process.alive?(relay)
      # Mob.Device dropped the relay's subscription.
      assert eventually(fn -> Mob.Device.subscribers() == [] end)

      :ok = Mob.Device.become_active()
      refute_receive {:egit_network, :available}, 100
    end

    test "the relay stops with its subscriber" do
      start_device(false)
      test = self()

      subscriber =
        spawn(fn ->
          :ok = MobEgit.Network.subscribe()
          send(test, :subscribed)
          receive do: (:stop -> :ok)
        end)

      assert_receive :subscribed
      assert [relay] = Mob.Device.subscribers()
      ref = Process.monitor(relay)

      send(subscriber, :stop)
      assert_receive {:DOWN, ^ref, :process, ^relay, _}
      assert eventually(fn -> Mob.Device.subscribers() == [] end)
    end
  end

  describe "through Egit.Repo" do
    @describetag :nif
    @describetag :tmp_dir

    # A fetch while the app is in the background is deferred, then runs
    # again once the app becomes active.
    test "a background fetch is deferred, then run once the app is active", %{tmp_dir: dir} do
      start_device(false)
      origin = Path.join(dir, "origin")
      git!(["init", "--quiet", origin])
      File.write!(Path.join(origin, "a.txt"), "a\n")
      git!(["-C", origin, "add", "a.txt"])
      git!(["-C", origin, "commit", "--quiet", "-m", "a"])

      clone = Path.join(dir, "clone")
      {:ok, repo} = Egit.clone("file://" <> origin, clone)
      assert_receive {:egit, ^repo, {:clone, :ok}}, 10_000

      # Nothing listens there: "failed to connect", a network error.
      git!(["-C", clone, "remote", "set-url", "origin", "http://127.0.0.1:1/x.git"])
      :ok = Egit.fetch(repo)
      assert_receive {:egit, ^repo, {:fetch, :deferred}}, 10_000

      git!(["-C", clone, "remote", "set-url", "origin", "file://" <> origin])
      Mob.Device.set_foreground(true)
      :ok = Mob.Device.become_active()

      assert_receive {:egit, ^repo, {:fetch, :ok}}, 10_000
      assert eventually(fn -> Mob.Device.subscribers() == [] end)
    end
  end

  defp git!(args) do
    env = [
      {"GIT_CONFIG_GLOBAL", "/dev/null"},
      {"GIT_AUTHOR_NAME", "mob_egit test"},
      {"GIT_AUTHOR_EMAIL", "mob_egit@example.invalid"},
      {"GIT_COMMITTER_NAME", "mob_egit test"},
      {"GIT_COMMITTER_EMAIL", "mob_egit@example.invalid"}
    ]

    {out, 0} = System.cmd("git", args, env: env, stderr_to_stdout: true)
    out
  end

  defp eventually(fun, tries \\ 50) do
    cond do
      fun.() -> true
      tries == 0 -> false
      true -> Process.sleep(20) && eventually(fun, tries - 1)
    end
  end
end
