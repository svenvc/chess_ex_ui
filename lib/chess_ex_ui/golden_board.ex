defmodule ChessUI.GoldenBoard do
  @moduledoc """
  The Golden Board anthology: 64 curated games in one pinned PGN file.

  The file is a verbatim copy of `inputs/anthology.pgn` from
  [golden-board](https://github.com/arlegotin/golden-board) at commit
  `3b422f02ca5968d481f688b9e9dd4ee3b9b1abbe`. It holds the seven tag roster
  of every game and the moves, without annotations.

  The anthology is read-only and never written to. The parsed games are kept
  in `:persistent_term`, keyed by the file's modification time and size, so
  the first reader pays for the parse and every later page is served from
  memory. `warm/0` loads them in the background at boot.

  A game is identified by a stable slug such as
  `01-garry-kasparov-veselin-topalov-1999`; the number keeps games that share
  players and year apart. Records have the same shape as
  `ChessUI.GameArchive.get/2`, so the replay view can read either source.
  """

  require Logger

  alias Chess.PGN

  @anthology_file "anthology/golden_board.pgn"
  @data_version 1
  @id_pattern ~r/\A\d{2}-[a-z0-9]+(?:-[a-z0-9]+)*\z/

  @doc """
  List every game as a summary, in the order of the anthology.

  A summary holds `:id`, `:number`, `:event`, `:site`, `:date`, `:year`,
  `:round`, `:white`, `:black`, `:result`, `:winner`, `:ply_count` and
  `:move_count`.
  """
  def list do
    data().summaries
  end

  @doc """
  Fetch one game by id.

  Returns `{:ok, %{id: id, path: path, pgn: pgn, summary: summary}}` or
  `:error` when the id is malformed or unknown.
  """
  def get(id) when is_binary(id) do
    if id?(id) do
      case Map.fetch(data().by_id, id) do
        {:ok, record} -> {:ok, record}
        :error -> :error
      end
    else
      :error
    end
  end

  def get(_id), do: :error

  @doc """
  Return one game as PGN text, written with `Chess.PGN`.
  """
  def pgn(id) do
    case get(id) do
      {:ok, record} -> {:ok, PGN.to_pgn(record.pgn)}
      :error -> :error
    end
  end

  @doc """
  Return true when `id` has the shape of an anthology id.

  A caller can reject malformed input before a lookup; `get/1` applies the
  same check itself.
  """
  def id?(id) when is_binary(id), do: Regex.match?(@id_pattern, id)
  def id?(_id), do: false

  @doc """
  Return the path of the pinned anthology file.
  """
  def path do
    Path.join(to_string(:code.priv_dir(:chess_ex_ui)), @anthology_file)
  end

  @doc """
  Parse and cache the anthology.
  """
  def warm do
    _data = data()
    :ok
  rescue
    error ->
      Logger.error("Could not load the Golden Board anthology: " <> Exception.message(error))

      :error
  end

  ## Cache

  defp data do
    path = path()
    %File.Stat{mtime: mtime, size: size} = File.stat!(path, time: :posix)
    key = {__MODULE__, @data_version, path}

    case :persistent_term.get(key, nil) do
      {%{mtime: ^mtime, size: ^size}, data} ->
        data

      _other ->
        data = load(path)
        :persistent_term.put(key, {%{mtime: mtime, size: size}, data})
        data
    end
  end

  defp load(path) do
    records =
      path
      |> File.read!()
      |> PGN.parse_all()
      |> Enum.with_index(1)
      |> Enum.map(fn {pgn, number} -> build(pgn, number, path) end)

    %{
      summaries: Enum.map(records, & &1.summary),
      by_id: Map.new(records, &{&1.id, &1})
    }
  end

  ## Records

  defp build(%PGN.Game{} = pgn, number, path) do
    headers = pgn.headers
    white = headers["White"] || "?"
    black = headers["Black"] || "?"
    date = headers["Date"]
    year = year(date)
    result = pgn.result || headers["Result"] || "*"
    ply_count = length(pgn.moves)
    id = id(number, white, black, year)

    summary = %{
      id: id,
      number: number,
      event: headers["Event"],
      site: headers["Site"],
      date: date,
      year: year,
      round: headers["Round"],
      white: white,
      black: black,
      result: result,
      winner: winner_name(result, white, black),
      ply_count: ply_count,
      move_count: div(ply_count + 1, 2)
    }

    %{id: id, path: path, pgn: pgn, summary: summary}
  end

  defp id(number, white, black, year) do
    number = number |> Integer.to_string() |> String.pad_leading(2, "0")

    Enum.join([number, slug(white), slug(black), year || "unknown"], "-")
  end

  defp slug(nil), do: "unknown"

  defp slug(text) do
    slug =
      text
      |> String.normalize(:nfd)
      |> String.replace(~r/[^A-Za-z0-9]+/, "-")
      |> String.trim("-")
      |> String.downcase()

    if slug == "", do: "unknown", else: slug
  end

  defp year(nil), do: nil

  defp year(date) do
    case Regex.run(~r/\A(\d{4})\z/, String.slice(date, 0, 4)) do
      [_, year] -> String.to_integer(year)
      _other -> nil
    end
  end

  defp winner_name("1-0", white, _black), do: white
  defp winner_name("0-1", _white, black), do: black
  defp winner_name(_result, _white, _black), do: nil
end
