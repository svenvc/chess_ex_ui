defmodule ChessUI.Engine do
  @moduledoc """
  The engine the game plays against.

  Strength is configured rather than hard-coded: `:engine_options` holds the
  options for the search (up to a 4-ply alpha-beta search within a time budget,
  consulting the opening book), and `:engine` names the engine module so tests
  can substitute a stub. Both live in `config/config.exs` and its environment
  variants.

  The search deepens one ply at a time and keeps the move from the deepest
  completed depth. It stops before the budget is spent, so a hard position
  plays a slightly shallower move instead of blocking the game.
  """

  alias Chess.{Game, Rules, Search}

  @default_options [strategy: :search, depth: 4, book: true, budget_ms: 5_000]

  # The next iteration is usually several times more expensive than the last
  # one. This is the same conservative estimate as `Chess.UCI.CLI`.
  @next_iteration_factor 16

  @doc """
  Play the engine's move for the side to move.

  Returns `{:ok, next_game, move}` or `{:error, status}`.
  """
  def play(%Game{} = game), do: play(game, options())

  @doc """
  Play the engine's move with explicit options.

  A `:search` strategy is time-bounded and deepens iteratively; other
  strategies are passed straight to the configured engine module.
  """
  def play(%Game{} = game, opts) do
    if engine() == Chess.Engine and Keyword.get(opts, :strategy, :best) == :search do
      play_search(game, opts)
    else
      engine().play(game, Keyword.delete(opts, :budget_ms))
    end
  end

  @doc """
  Return the options passed to the engine, as configured.
  """
  def options,
    do: Application.get_env(:chess_ex_ui, :engine_options, @default_options)

  @doc """
  Return a compact, human-readable description of the engine configuration.

  The description is written into the PGN of a completed game, so a later
  reader knows how strong the opponent was.
  """
  def description do
    options()
    |> Enum.map_join(", ", fn
      {:strategy, strategy} -> to_string(strategy)
      {:depth, depth} -> "depth #{depth}"
      {:budget_ms, budget} -> "budget #{budget} ms"
      {:book, true} -> "book on"
      {:book, false} -> "book off"
      {key, value} -> "#{key} #{value}"
    end)
  end

  ## Search

  # Iterative deepening with a hard deadline. Every depth runs in its own task,
  # so an iteration that overruns the remaining budget can be killed instead of
  # delaying the game.
  defp play_search(game, opts) do
    max_depth = max(Keyword.get(opts, :depth, 4), 1)
    budget = max(Keyword.get(opts, :budget_ms, 5_000), 0)
    deadline = now() + budget
    # Iterative deepening is deterministic: the move from the deepest completed
    # depth is the move that gets played.
    search_opts = Keyword.take(opts, [:book])

    result =
      Enum.reduce_while(1..max_depth, nil, fn depth, best ->
        if depth > 1 and expired?(deadline) do
          {:halt, best}
        else
          iteration_started = now()

          case search_depth(game, depth, search_opts, deadline - iteration_started) do
            {:ok, move} ->
              if depth == max_depth or
                   not likely_in_budget?(deadline, now() - iteration_started) do
                {:halt, move}
              else
                {:cont, move}
              end

            :timeout ->
              {:halt, best}

            {:error, status} ->
              {:halt, {:error, status}}
          end
        end
      end)

    case result do
      {:error, status} -> {:error, status}
      nil -> fallback(game)
      move -> {:ok, Rules.apply(game, move), move}
    end
  end

  defp search_depth(game, depth, search_opts, timeout) do
    task =
      Task.async(fn ->
        Search.best_move(game, Keyword.merge(search_opts, depth: depth, randomize: false))
      end)

    case Task.yield(task, max(timeout, 0)) || Task.shutdown(task, :brutal_kill) do
      {:ok, {:ok, move, _score}} -> {:ok, move}
      {:ok, {:error, status}} -> {:error, status}
      {:exit, reason} -> {:error, reason}
      nil -> :timeout
    end
  end

  # A last resort when even the first depth does not fit: the static one-ply
  # evaluation is cheap and always yields a legal move for an ongoing game.
  defp fallback(game) do
    Chess.Engine.play(game, strategy: :best, randomize: false)
  end

  # Do not start the next iteration when the current one suggests that it
  # would overrun the time budget. A search iteration cannot be interrupted
  # halfway, so this is only a heuristic; the constant is deliberately
  # conservative because deeper iterations grow quickly.
  defp likely_in_budget?(deadline, iteration) do
    now() + iteration * @next_iteration_factor < deadline
  end

  defp expired?(deadline), do: now() >= deadline

  defp now, do: System.monotonic_time(:millisecond)

  defp engine, do: Application.get_env(:chess_ex_ui, :engine, Chess.Engine)
end
