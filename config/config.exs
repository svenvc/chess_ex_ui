# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :chess_ex_ui,
  namespace: ChessUI,
  generators: [timestamp_type: :utc_datetime]

# The engine searches up to 4 plies within a 5 second budget and uses the
# opening book when the position is known. See `ChessUI.Engine`.
config :chess_ex_ui,
  engine_options: [strategy: :search, depth: 4, book: true, budget_ms: 5_000],
  engine_min_think_ms: 400

# Completed games are stored as PGN files. The directory is resolved at
# runtime by `ChessUI.GameArchive` (default `var/games`) and can be overridden
# with CHESS_EX_UI_GAMES_DIR; see config/runtime.exs.

# The anonymous REST API keeps in-progress games in memory, so its resources
# are bounded. See `ChessUI.Api.Config`.
config :chess_ex_ui, :api,
  max_games: 1_000,
  max_games_per_ip: 20,
  game_ttl_seconds: 3_600,
  max_game_age_seconds: 86_400,
  engine_timeout_ms: 10_000,
  max_engine_concurrency: 4,
  rate_limit: %{create: {10, 60}, move: {60, 60}, read: {120, 60}}

# Rewrite the connection from X-Forwarded-* headers only when the deployment
# trusts its reverse proxy. In production the list comes from
# CHESS_EX_UI_PROXY_REWRITE_ON; see config/runtime.exs and
# ChessUIWeb.Plugs.ProxyRewrite.
config :chess_ex_ui, proxy_rewrite_on: []

# Configures the endpoint
config :chess_ex_ui, ChessUIWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [
      html: ChessUIWeb.ErrorHTML,
      json: ChessUIWeb.ErrorJSON,
      text: ChessUIWeb.Api.ErrorText
    ],
    layout: false
  ],
  pubsub_server: ChessUI.PubSub,
  live_view: [signing_salt: "vUVLAO0L"]

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  chess_ex_ui: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.1.7",
  chess_ex_ui: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__)
  ]

# Configures Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Expose the environment for future reference
config :chess_ex_ui, :config_env, config_env()

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
