defmodule ChessUIWeb.GameDownloadController do
  @moduledoc """
  Serves an archived or golden game as a downloadable PGN file.
  """

  use ChessUIWeb, :controller

  alias ChessUI.{GameArchive, GoldenBoard}

  plug :put_cors_headers

  def download(conn, %{"id" => id}) do
    case GameArchive.file_path(id) do
      {:ok, path} ->
        conn
        |> put_pgn_headers("chess-ex-#{id}.pgn")
        |> send_file(200, path)

      :error ->
        not_found(conn)
    end
  end

  def download_golden(conn, %{"id" => id}) do
    case GoldenBoard.pgn(id) do
      {:ok, pgn} ->
        conn
        |> put_pgn_headers("golden-board-#{id}.pgn")
        |> send_resp(200, pgn)

      :error ->
        not_found(conn)
    end
  end

  defp put_cors_headers(conn, _opts) do
    conn
    |> put_resp_header("access-control-allow-origin", "*")
    |> put_resp_header("access-control-expose-headers", "content-disposition")
  end

  defp put_pgn_headers(conn, filename) do
    conn
    |> put_resp_content_type("application/x-chess-pgn")
    |> put_resp_header("content-disposition", "attachment; filename=\"#{filename}\"")
  end

  defp not_found(conn) do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(404, "Game not found")
  end
end
