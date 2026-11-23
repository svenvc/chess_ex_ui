defmodule ChessUIWeb.GameFormatTest do
  use ExUnit.Case, async: true

  import ChessUIWeb.GameFormat, only: [date: 1, result_class: 1, round_label: 1]

  test "formats a full PGN date" do
    assert date("1999.01.20") == "1999-01-20"
  end

  test "formats a PGN date with unknown parts" do
    assert date("1958.08.??") == "1958-08"
    assert date("1958.??.??") == "1958"
  end

  test "formats a missing or unreadable date" do
    assert date(nil) == "—"
    assert date("?") == "—"
    assert date("2026-10-21") == "—"
  end

  test "labels a round and hides an unknown one" do
    assert round_label("4") == "Round 4"
    assert round_label("?") == nil
    assert round_label("-") == nil
    assert round_label(nil) == nil
  end

  test "gives each result its own badge" do
    assert result_class("1-0") =~ "bg-base-100"
    assert result_class("0-1") =~ "bg-base-content"
    assert result_class("1/2-1/2") =~ "bg-base-200"
    assert result_class("*") =~ "bg-base-100"
  end
end
