# The tests through Egit.Repo need egit's host NIF, which egit builds in the
# test build against the system libgit2 (EGIT_HOST_NIF=0 skips it). Without
# it they are excluded.
nif? =
  try do
    :git.open(System.tmp_dir!())
    true
  rescue
    ErlangError -> true
  catch
    :error, {:not_loaded, _} -> false
  end

ExUnit.start(exclude: if(nif?, do: [], else: [:nif]))
