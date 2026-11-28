defmodule ChessUIWeb.GoldenLive do
  @moduledoc """
  The Golden Board anthology: 64 curated games as a table.

  The page reads the pinned anthology through `ChessUI.GoldenBoard` and lists
  every game with its metadata, a link to the read-only replay and a PGN
  download. The order is the order of the anthology.
  """

  use ChessUIWeb, :live_view

  import ChessUIWeb.GameFormat, only: [date: 1, result_class: 1, round_label: 1]

  alias ChessUI.GoldenBoard

  @impl true
  def mount(_params, _session, socket) do
    games = GoldenBoard.list()

    {:ok,
     socket
     |> assign(:page_title, "Golden Board")
     |> assign(:total, length(games))
     |> assign(:year_span, year_span(games))
     |> assign(:stat_cards, stat_cards(games))
     |> stream(:games, games, dom_id: &"golden-game-#{&1.id}")}
  end

  defp stat_cards(games) do
    [
      {"stat-total", "Games", length(games)},
      {"stat-white-wins", "White wins", Enum.count(games, &(&1.result == "1-0"))},
      {"stat-black-wins", "Black wins", Enum.count(games, &(&1.result == "0-1"))},
      {"stat-draws", "Draws", Enum.count(games, &(&1.result == "1/2-1/2"))}
    ]
  end

  defp year_span(games) do
    case games |> Enum.map(& &1.year) |> Enum.reject(&is_nil/1) do
      [] -> nil
      years -> "#{Enum.min(years)}–#{Enum.max(years)}"
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} bare scroll>
      <div class="mx-auto w-full max-w-6xl space-y-6">
        <header class="flex flex-col gap-4 sm:flex-row sm:items-start sm:justify-between">
          <div class="space-y-2">
            <p class="text-[0.65rem] font-semibold uppercase tracking-[0.18em] text-base-content/50">
              Curated anthology
            </p>
            <h1 class="text-2xl font-semibold tracking-tight text-base-content">
              The Golden Board
            </h1>
            <p class="max-w-2xl text-sm leading-6 text-base-content/60">
              64 beautiful games from
              <a
                href="https://artemlegotin.com/golden-board"
                target="_blank"
                rel="noreferrer"
                class="font-semibold text-base-content/80 underline decoration-dotted underline-offset-2 transition hover:text-base-content"
              >
                The Golden Board
              </a>
              by Artem Legotin<span :if={@year_span}> ({@year_span})</span>. Use
              <span class="font-semibold text-base-content/80">View</span>
              to replay a game or <span class="font-semibold text-base-content/80">PGN</span>
              to download it.
            </p>
          </div>

          <div class="flex shrink-0 flex-wrap items-center gap-2">
            <Layouts.theme_toggle />

            <.link
              id="golden-history"
              navigate={~p"/history"}
              title="History of completed games"
              class="inline-flex w-fit items-center gap-1.5 rounded-lg border border-base-300 bg-base-100/70 px-3.5 py-2 text-sm font-semibold text-base-content shadow-sm transition hover:bg-base-200 hover:shadow-md"
            >
              <.icon name="hero-trophy" class="size-3.5" /> Hall of fame
            </.link>
            <.link
              id="golden-play"
              navigate={~p"/"}
              title="Play a game"
              class="inline-flex w-fit items-center gap-1.5 rounded-lg bg-base-content px-3.5 py-2 text-sm font-semibold text-base-100 shadow-sm transition hover:bg-base-content/85 hover:shadow-md"
            >
              <.icon name="hero-play" class="size-3.5" /> Play
            </.link>
          </div>
        </header>

        <section id="golden-stats" class="grid grid-cols-2 gap-3 sm:grid-cols-4">
          <div
            :for={{stat_id, label, value} <- @stat_cards}
            id={stat_id}
            class="rounded-xl border border-base-300 bg-base-100/90 p-4 shadow-sm backdrop-blur"
          >
            <p class="text-[0.65rem] font-semibold uppercase tracking-[0.18em] text-base-content/50">
              {label}
            </p>
            <p class="mt-1 text-2xl font-semibold tabular-nums text-base-content">
              {value}
            </p>
          </div>
        </section>

        <section class="overflow-hidden rounded-xl border border-base-300 bg-base-100/90 shadow-sm backdrop-blur">
          <div class="flex items-center justify-between gap-3 border-b border-base-300/70 px-4 py-3">
            <h2 class="text-[0.65rem] font-semibold uppercase tracking-[0.18em] text-base-content/50">
              Games
            </h2>
            <span class="rounded-full bg-base-200 px-2 py-0.5 font-mono text-[0.7rem] font-semibold text-base-content/70">
              {@total}
            </span>
          </div>

          <div class="overflow-x-auto">
            <table class="w-full min-w-[52rem] border-collapse text-left text-sm">
              <thead>
                <tr class="border-b border-base-300/70 text-[0.65rem] uppercase tracking-wider text-base-content/45">
                  <th class="px-4 py-2.5 font-medium">#</th>
                  <th class="px-3 py-2.5 font-medium">Date</th>
                  <th class="px-3 py-2.5 font-medium">White</th>
                  <th class="px-3 py-2.5 font-medium">Black</th>
                  <th class="px-3 py-2.5 font-medium">Result</th>
                  <th class="px-3 py-2.5 font-medium">Event</th>
                  <th class="px-3 py-2.5 text-right font-medium">Moves</th>
                  <th class="px-4 py-2.5 text-right font-medium">
                    <span class="sr-only">Actions</span>
                  </th>
                </tr>
              </thead>

              <tbody id="games" phx-update="stream" class="divide-y divide-base-300/60">
                <tr
                  :for={{dom_id, game} <- @streams.games}
                  id={dom_id}
                  data-number={game.number}
                  data-result={game.result}
                  data-year={game.year}
                  class="align-middle transition hover:bg-base-200/40"
                >
                  <td class="px-4 py-3 font-mono text-xs tabular-nums text-base-content/45">
                    {game.number}
                  </td>
                  <td class="whitespace-nowrap px-3 py-3 font-mono text-xs tabular-nums text-base-content/70">
                    {date(game.date)}
                  </td>
                  <td class="px-3 py-3 font-semibold text-base-content">{game.white}</td>
                  <td class="px-3 py-3 font-semibold text-base-content">{game.black}</td>
                  <td class="px-3 py-3">
                    <span class={[
                      "rounded-full border px-2 py-0.5 font-mono text-[0.7rem] font-semibold tabular-nums",
                      result_class(game.result)
                    ]}>
                      {game.result}
                    </span>
                  </td>
                  <td class="max-w-64 px-3 py-3">
                    <p class="truncate text-xs font-medium text-base-content/80">
                      {game.event}
                    </p>
                    <p class="truncate text-[0.7rem] text-base-content/45">
                      {game.site}
                      <span :if={round_label(game.round)}> · {round_label(game.round)}</span>
                    </p>
                  </td>
                  <td class="px-3 py-3 text-right font-mono text-xs tabular-nums text-base-content/60">
                    {game.move_count}
                  </td>
                  <td class="px-4 py-3">
                    <div class="flex items-center justify-end gap-2">
                      <.link
                        id={"golden-view-#{game.id}"}
                        navigate={~p"/golden/#{game.id}"}
                        class="inline-flex items-center gap-1.5 rounded-lg border border-base-300 bg-base-100/70 px-2.5 py-1.5 text-xs font-semibold text-base-content shadow-sm transition hover:bg-base-200 hover:shadow-md"
                      >
                        <.icon name="hero-play" class="size-3.5" /> View
                      </.link>
                      <.link
                        id={"golden-download-#{game.id}"}
                        href={~p"/golden/#{game.id}/download"}
                        download
                        class="inline-flex items-center gap-1.5 rounded-lg border border-base-300 bg-base-100/70 px-2.5 py-1.5 text-xs font-semibold text-base-content shadow-sm transition hover:bg-base-200 hover:shadow-md"
                      >
                        <.icon name="hero-arrow-down-tray" class="size-3.5" /> PGN
                      </.link>
                    </div>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </section>

        <p class="pb-2 text-center text-xs text-base-content/40">
          The anthology is a verbatim copy of the
          <a
            href="https://github.com/arlegotin/golden-board/blob/3b422f02ca5968d481f688b9e9dd4ee3b9b1abbe/inputs/anthology.pgn"
            target="_blank"
            rel="noreferrer"
            class="underline decoration-dotted underline-offset-2 transition hover:text-base-content/70"
          >
            Golden Board PGN
          </a>
          by Artem Legotin.
        </p>
      </div>
    </Layouts.app>
    """
  end
end
