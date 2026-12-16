defmodule ChessUIWeb.GoldenLiveTest do
  use ChessUIWeb.ConnCase

  import Phoenix.LiveViewTest

  alias ChessUI.GoldenBoard

  @first "01-garry-kasparov-veselin-topalov-1999"
  @replay "03-viswanathan-anand-veselin-topalov-2005"

  test "lists all 64 games with their metadata and actions", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/golden")

    assert has_element?(view, "#stat-total", "64")
    assert has_element?(view, "#stat-white-wins", "39")
    assert has_element?(view, "#stat-black-wins", "16")
    assert has_element?(view, "#stat-draws", "9")
    assert has_element?(view, "#golden-play[href='/']")
    assert has_element?(view, "#golden-history[href='/history']")
    assert has_element?(view, "#theme-toggle")

    document = LazyHTML.from_fragment(html)

    ids =
      document
      |> LazyHTML.query("#games > tr")
      |> LazyHTML.attribute("id")

    last = List.last(GoldenBoard.list())

    assert length(ids) == 64
    assert hd(ids) == "golden-game-#{@first}"
    assert List.last(ids) == "golden-game-#{last.id}"

    assert has_element?(view, "#golden-game-#{@first}[data-number='1'][data-result='1-0']")

    assert has_element?(
             view,
             "#golden-game-#{@first}",
             "Garry Kasparov"
           )

    assert has_element?(view, "#golden-game-#{@first}", "Wijk aan Zee")
    assert has_element?(view, "#golden-game-#{@first}", "1999-01-20")

    assert has_element?(view, "#golden-view-#{@first}[href='/golden/#{@first}']")

    assert has_element?(
             view,
             "#golden-download-#{@first}[href='/golden/#{@first}/download']"
           )

    assert has_element?(view, "#golden-game-#{last.id}", "Max Euwe")
  end

  test "replays a golden game with its own metadata", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/golden/#{@replay}")

    assert has_element?(view, "#board[data-orientation='white']")
    assert has_element?(view, "#replay-step", "Move 120 of 120")
    assert has_element?(view, "#replay-status", "drawn by threefold repetition")
    assert has_element?(view, "#replay-move-120")

    assert has_element?(view, "#golden-meta", "M-Tel Masters")
    assert has_element?(view, "#golden-meta", "Sofia")
    assert has_element?(view, "#golden-meta", "2005-05-12")
    assert has_element?(view, "#golden-meta", "Viswanathan Anand")
    assert has_element?(view, "#golden-meta", "1/2-1/2")
    refute has_element?(view, "#golden-meta", "Duration")

    assert has_element?(view, "#back-to-golden[href='/golden']")
    assert has_element?(view, "#theme-toggle")
    refute has_element?(view, "#back-to-history")

    assert has_element?(
             view,
             "#download-pgn[href='/golden/#{@replay}/download']"
           )

    refute has_element?(view, "#game-id")
    refute render(view) =~ "phx-click=\"square_click\""

    view |> element("#replay-prev") |> render_click()
    assert has_element?(view, "#replay-step", "Move 119 of 120")

    view |> element("#replay-first") |> render_click()
    assert has_element?(view, "#replay-step", "Start position")
  end

  test "redirects to the golden table for an unknown game", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/golden"}}} =
             live(conn, ~p"/golden/99-nobody")
  end

  test "downloads one game as PGN", %{conn: conn} do
    conn = get(conn, ~p"/golden/#{@replay}/download")

    assert response(conn, 200) =~ ~s([Event "M-Tel Masters"])
    assert response(conn, 200) =~ ~s([White "Viswanathan Anand"])
    assert get_resp_header(conn, "content-type") |> hd() =~ "application/x-chess-pgn"

    assert get_resp_header(conn, "content-disposition") |> hd() =~
             "golden-board-#{@replay}.pgn"

    assert get_resp_header(conn, "access-control-allow-origin") == ["*"]

    assert get_resp_header(conn, "access-control-expose-headers") == ["content-disposition"]
  end

  test "returns 404 for an unknown golden download", %{conn: conn} do
    conn = get(conn, ~p"/golden/99-nobody/download")

    assert response(conn, 404) == "Game not found"
    assert get_resp_header(conn, "access-control-allow-origin") == ["*"]
  end
end
