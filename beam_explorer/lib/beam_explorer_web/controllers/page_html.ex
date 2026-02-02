defmodule BeamExplorerWeb.PageHTML do
  @moduledoc """
  This module contains pages rendered by PageController.

  See the `page_html` directory for all templates available.
  """
  use BeamExplorerWeb, :html

  embed_templates "page_html/*"
end
