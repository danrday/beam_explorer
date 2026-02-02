defmodule BeamExplorerWeb.PageController do
  use BeamExplorerWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
