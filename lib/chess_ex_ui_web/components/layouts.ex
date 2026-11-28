defmodule ChessUIWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use ChessUIWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  attr :bare, :boolean,
    default: false,
    doc: "render only the page content, without the application header and chrome"

  attr :wide, :boolean,
    default: false,
    doc: "use the wider content column in the application shell"

  attr :scroll, :boolean,
    default: false,
    doc: "let the bare layout grow and scroll with its content"

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <%= if @bare do %>
      <main class={["p-3 sm:p-4", if(@scroll, do: "min-h-dvh", else: "h-dvh overflow-hidden")]}>
        <div class={["mx-auto w-full max-w-[1400px]", if(@scroll, do: "", else: "h-full")]}>
          {render_slot(@inner_block)}
        </div>
      </main>
    <% else %>
      <header class="flex items-center justify-between border-b border-base-300 bg-base-100/80 px-4 py-3 backdrop-blur sm:px-6 lg:px-8">
        <div class="flex-1">
          <.link navigate={~p"/"} class="flex w-fit items-center gap-2">
            <img src={~p"/images/logo.svg"} width="32" alt="" />
            <span class="text-sm font-semibold tracking-tight text-base-content">ChessEx</span>
          </.link>
        </div>
        <nav class="flex items-center gap-3" aria-label="Main">
          <.link
            navigate={~p"/game"}
            class="rounded-lg bg-base-content px-3.5 py-2 text-sm font-semibold text-base-100 transition hover:opacity-80"
          >
            Play
          </.link>
          <.link
            id="nav-history"
            navigate={~p"/history"}
            class="rounded-lg px-3 py-2 text-sm font-semibold text-base-content/70 transition hover:bg-base-200 hover:text-base-content"
          >
            History
          </.link>
          <.theme_toggle align={:right} />
        </nav>
      </header>

      <main class={["px-4 sm:px-6 lg:px-8", if(@wide, do: "py-10", else: "py-20")]}>
        <div class={["mx-auto space-y-4", if(@wide, do: "max-w-5xl", else: "max-w-2xl")]}>
          {render_slot(@inner_block)}
        </div>
      </main>
    <% end %>

    <.flash_group flash={@flash} />
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title="We can't find the internet"
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        Attempting to reconnect
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title="Something went wrong!"
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        Attempting to reconnect
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @theme_options [
    %{value: "system", label: "System", icon: "hero-computer-desktop"},
    %{value: "light", label: "Light", icon: "hero-sun"},
    %{value: "dark", label: "Dark", icon: "hero-moon"}
  ]

  attr :align, :atom,
    default: :left,
    values: [:left, :right],
    doc: "which edge of the trigger the menu aligns to"

  @doc """
  Provides a dark / light / system theme menu based on the themes defined in
  app.css.

  The selection is client-side only: the buttons dispatch `phx:set-theme`,
  which the script in root.html.heex turns into a `localStorage` entry and a
  `data-theme` attribute on `<html>`. See that script for the boot-time theme.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div
      id="theme-menu"
      class="relative"
      phx-click-away={close_theme_menu()}
      phx-window-keydown={close_theme_menu()}
      phx-key="Escape"
    >
      <button
        id="theme-toggle"
        type="button"
        title="Theme"
        aria-label="Theme"
        aria-haspopup="menu"
        aria-expanded="false"
        phx-click={
          JS.toggle_class("hidden", to: "#theme-options")
          |> JS.toggle_attribute({"aria-expanded", "true", "false"}, to: "#theme-toggle")
        }
        class="inline-flex size-8 items-center justify-center rounded-lg border border-base-300 bg-base-100/70 text-base-content/60 shadow-sm transition hover:bg-base-200 hover:text-base-content focus:outline-none focus-visible:ring-2 focus-visible:ring-primary"
      >
        <.icon name="hero-computer-desktop" class="theme-icon theme-icon-system size-4" />
        <.icon name="hero-sun" class="theme-icon theme-icon-light size-4" />
        <.icon name="hero-moon" class="theme-icon theme-icon-dark size-4" />
      </button>

      <div
        id="theme-options"
        role="menu"
        aria-label="Theme"
        class={[
          "absolute top-full z-50 mt-2 hidden w-40 overflow-hidden rounded-xl border border-base-300 bg-base-100 p-1 shadow-xl",
          if(@align == :right, do: "right-0", else: "left-0")
        ]}
      >
        <button
          :for={option <- theme_options()}
          id={"theme-option-#{option.value}"}
          type="button"
          role="menuitem"
          data-phx-theme={option.value}
          data-theme-option={option.value}
          phx-click={
            JS.dispatch("phx:set-theme")
            |> JS.add_class("hidden", to: "#theme-options")
            |> JS.set_attribute({"aria-expanded", "false"}, to: "#theme-toggle")
            |> JS.focus(to: "#theme-toggle")
          }
          class="flex w-full items-center gap-2 rounded-lg px-2.5 py-1.5 text-left text-sm font-medium text-base-content/70 transition hover:bg-base-200 hover:text-base-content focus:outline-none focus-visible:ring-2 focus-visible:ring-primary"
        >
          <.icon name={option.icon} class="size-4 text-base-content/50" />
          {option.label}
        </button>
      </div>
    </div>
    """
  end

  defp theme_options, do: @theme_options

  defp close_theme_menu do
    JS.add_class("hidden", to: "#theme-options")
    |> JS.set_attribute({"aria-expanded", "false"}, to: "#theme-toggle")
  end
end
