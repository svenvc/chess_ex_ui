defmodule ChessUIWeb.GameFormat do
  @moduledoc """
  Formatting helpers for the game history and replay views.
  """

  alias ChessUI.SystemInfo

  @doc "Format a UTC timestamp for display."
  def datetime(%DateTime{} = date_time) do
    Calendar.strftime(date_time, "%Y-%m-%d %H:%M:%S UTC")
  end

  def datetime(_date_time), do: "—"

  @doc "Format a duration in seconds."
  def duration(seconds) when is_integer(seconds) and seconds >= 0 do
    case SystemInfo.format_duration(seconds) do
      "" -> "0s"
      text -> text
    end
  end

  def duration(_seconds), do: "—"

  @doc """
  Format a PGN date, which may be partial.

  `1999.01.20` becomes `1999-01-20`, `1958.08.??` becomes `1958-08` and
  `1958.??.??` becomes `1958`. An unknown date is a dash.
  """
  def date(value) when is_binary(value) do
    case Regex.run(~r/\A(\d{4})(?:\.(\d{2}|\?\?))?(?:\.(\d{2}|\?\?))?\z/, value) do
      [_, year, month, day] when month != "??" and day != "??" ->
        Enum.join([year, month, day], "-")

      [_, year, month, _day] when month != "??" ->
        Enum.join([year, month], "-")

      [_, year, month] when month != "??" ->
        Enum.join([year, month], "-")

      [_, year | _rest] ->
        year

      _other ->
        "—"
    end
  end

  def date(_value), do: "—"

  @doc "Return the badge classes for a PGN result."
  def result_class("1-0"), do: "border-base-content/20 bg-base-100 text-base-content"
  def result_class("0-1"), do: "border-base-content/20 bg-base-content text-base-100"
  def result_class("1/2-1/2"), do: "border-base-300 bg-base-200 text-base-content/70"
  def result_class(_result), do: "border-base-300 bg-base-100 text-base-content/60"

  @doc "Return a PGN round label, or nil when the round is unknown."
  def round_label(round) when round in [nil, "", "?", "-"], do: nil
  def round_label(round), do: "Round #{round}"

  @doc "Return the human-readable outcome of a completed game."
  def outcome_label(:visitor_win), do: "Visitor wins"
  def outcome_label(:engine_win), do: "Engine wins"
  def outcome_label(:draw), do: "Draw"
  def outcome_label(:unfinished), do: "Unfinished"
  def outcome_label(_outcome), do: "Completed"

  @doc "Return the badge classes for an outcome."
  def outcome_class(:visitor_win), do: "border-success/30 bg-success/10 text-success"
  def outcome_class(:engine_win), do: "border-error/30 bg-error/10 text-error"
  def outcome_class(:draw), do: "border-base-300 bg-base-200 text-base-content/70"
  def outcome_class(_outcome), do: "border-base-300 bg-base-200 text-base-content/60"

  @doc "Return a short form of a game id."
  def short_id(id) when is_binary(id) and byte_size(id) > 8, do: String.slice(id, 0, 8)
  def short_id(id), do: id
end
