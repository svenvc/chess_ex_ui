defmodule ChessUI.EngineTest do
  use ExUnit.Case, async: true

  alias ChessUI.Engine

  test "description lists the options without the word strategy" do
    description = Engine.description()

    assert description =~ "best"
    assert description =~ "book off"
    refute description =~ "strategy"
  end

  test "searches within the time budget and returns a legal move" do
    game = Chess.Game.new()

    started = System.monotonic_time(:millisecond)

    assert {:ok, next_game, move} =
             Engine.play(game,
               strategy: :search,
               depth: 4,
               book: false,
               budget_ms: 100
             )

    elapsed = System.monotonic_time(:millisecond) - started

    assert Chess.Rules.legal_move?(game, move)
    assert next_game.side_to_move == :black
    assert elapsed < 2_000
  end

  test "falls back to a one-ply move when the budget is exhausted" do
    game = Chess.Game.new()

    assert {:ok, _next_game, move} =
             Engine.play(game, strategy: :search, depth: 4, book: false, budget_ms: 0)

    assert Chess.Rules.legal_move?(game, move)
  end
end
