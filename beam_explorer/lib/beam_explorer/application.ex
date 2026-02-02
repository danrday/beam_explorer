defmodule BeamExplorer.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      BeamExplorerWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:beam_explorer, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: BeamExplorer.PubSub},
      # Start a worker by calling: BeamExplorer.Worker.start_link(arg)
      # {BeamExplorer.Worker, arg},
      # Start to serve requests, typically the last entry
      BeamExplorerWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: BeamExplorer.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    BeamExplorerWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
