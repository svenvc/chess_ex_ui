defmodule ChessUI.GoldenBoardTest do
  use ExUnit.Case, async: true

  alias Chess.PGN
  alias ChessUI.GoldenBoard

  test "lists the 64 games of the anthology in its own order" do
    games = GoldenBoard.list()

    assert length(games) == 64
    assert Enum.map(games, & &1.number) == Enum.to_list(1..64)

    first = hd(games)

    assert first.event == "Hoogovens tournament"
    assert first.site == "Wijk aan Zee"
    assert first.date == "1999.01.20"
    assert first.year == 1999
    assert first.round == "4"
    assert first.white == "Garry Kasparov"
    assert first.black == "Veselin Topalov"
    assert first.result == "1-0"
    assert first.winner == "Garry Kasparov"
    assert first.ply_count == 87
    assert first.move_count == 44

    last = List.last(games)

    assert last.white == "Efim Geller"
    assert last.black == "Max Euwe"
    assert last.result == "0-1"
    assert last.year == 1953
  end

  test "the games add up to 39 white wins, 16 black wins and 9 draws" do
    games = GoldenBoard.list()

    assert Enum.count(games, &(&1.result == "1-0")) == 39
    assert Enum.count(games, &(&1.result == "0-1")) == 16
    assert Enum.count(games, &(&1.result == "1/2-1/2")) == 9
    assert games |> Enum.map(& &1.ply_count) |> Enum.sum() == 6_890
  end

  test "every game has a unique, well-formed id" do
    ids = Enum.map(GoldenBoard.list(), & &1.id)

    assert ids == Enum.uniq(ids)
    assert Enum.all?(ids, &GoldenBoard.id?/1)

    assert GoldenBoard.id?("01-garry-kasparov-veselin-topalov-1999")
    refute GoldenBoard.id?("../secrets")
    refute GoldenBoard.id?("01-garry_kasparov")
    refute GoldenBoard.id?(nil)
  end

  test "fetches one game with the same record shape as the archive" do
    id = "01-garry-kasparov-veselin-topalov-1999"

    assert {:ok, record} = GoldenBoard.get(id)
    assert record.id == id
    assert record.summary.id == id
    assert record.summary.number == 1
    assert record.path == GoldenBoard.path()
    assert %PGN.Game{} = record.pgn
    assert length(record.pgn.moves) == 87
  end

  test "returns an error for an unknown or malformed game" do
    assert :error = GoldenBoard.get("99-nobody")
    assert :error = GoldenBoard.get("../secrets")
    assert :error = GoldenBoard.get(nil)
  end

  test "writes one game back as PGN text" do
    id = "03-viswanathan-anand-veselin-topalov-2005"

    assert {:ok, text} = GoldenBoard.pgn(id)
    assert text =~ ~s([Event "M-Tel Masters"])
    assert text =~ ~s([White "Viswanathan Anand"])
    assert text =~ "1/2-1/2"

    pgn = PGN.parse(text)
    assert pgn.moves == GoldenBoard.get(id) |> elem(1) |> Map.get(:pgn) |> Map.get(:moves)

    assert :error = GoldenBoard.pgn("99-nobody")
  end

  test "reads the games that promote a pawn of Black" do
    anand = "03-viswanathan-anand-veselin-topalov-2005"
    kramnik = "49-vladimir-kramnik-levon-aronian-2013"

    assert {:ok, record} = GoldenBoard.get(anand)
    assert Enum.at(record.pgn.moves, 109) == {:promotion, :e2, :e1, :q}

    assert {:ok, record} = GoldenBoard.get(kramnik)
    assert Enum.at(record.pgn.moves, 121) == {:promotion, :b2, :b1, :q}
  end

  test "serves the parsed anthology from the cache" do
    assert GoldenBoard.list() == GoldenBoard.list()
  end
end
