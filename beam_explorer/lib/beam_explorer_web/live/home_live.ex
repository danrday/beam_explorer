defmodule BeamExplorerWeb.HomeLive do
  use BeamExplorerWeb, :live_view

  alias BeamExplorer.TableOfContents
  alias BeamExplorer.ProcessExplorer

  @impl true
  def mount(_params, _session, socket) do
    system_info = ProcessExplorer.system_info()

    {:ok,
     assign(socket,
       page_title: "BEAM Explorer",
       chapters_by_part: TableOfContents.chapters_by_part(),
       parts: TableOfContents.parts(),
       system_info: system_info
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-900 text-gray-100">
      <header class="bg-gray-800 border-b border-gray-700">
        <div class="max-w-7xl mx-auto px-4 py-6">
          <h1 class="text-3xl font-bold text-emerald-400">BEAM Explorer</h1>
          <p class="text-gray-400 mt-2">
            An interactive companion to "The BEAM Book" by Erik Stenman
          </p>
        </div>
      </header>

      <main class="max-w-7xl mx-auto px-4 py-8">
        <!-- System Stats Banner -->
        <div class="bg-gray-800 rounded-lg p-6 mb-8 border border-gray-700">
          <h2 class="text-lg font-semibold text-emerald-400 mb-4">Current BEAM State</h2>
          <div class="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-4">
            <.stat_card label="Processes" value={@system_info.process_count} />
            <.stat_card label="Schedulers" value={@system_info.schedulers_online} />
            <.stat_card label="Atoms" value={@system_info.atom_count} />
            <.stat_card label="ETS Tables" value={@system_info.ets_count} />
            <.stat_card label="Word Size" value={"#{@system_info.wordsize}-bit"} />
            <.stat_card label="OTP Version" value={@system_info.otp_release} />
          </div>
        </div>

        <!-- Quick Links -->
        <div class="grid md:grid-cols-2 gap-6 mb-8">
          <.link navigate={~p"/explore/processes"} class="block">
            <div class="bg-gray-800 rounded-lg p-6 border border-gray-700 hover:border-emerald-500 transition-colors">
              <h3 class="text-xl font-semibold text-emerald-400 mb-2">Process Explorer</h3>
              <p class="text-gray-400">
                Inspect running processes, view their heap/stack sizes, message queues,
                and understand how BEAM manages lightweight processes.
              </p>
            </div>
          </.link>

          <.link navigate={~p"/explore/memory"} class="block">
            <div class="bg-gray-800 rounded-lg p-6 border border-gray-700 hover:border-emerald-500 transition-colors">
              <h3 class="text-xl font-semibold text-emerald-400 mb-2">Memory Inspector</h3>
              <p class="text-gray-400">
                Explore memory allocation, garbage collection statistics,
                and see how BEAM manages memory across the system.
              </p>
            </div>
          </.link>
        </div>

        <!-- Table of Contents -->
        <h2 class="text-2xl font-bold text-white mb-6">Table of Contents</h2>

        <div class="space-y-8">
          <%= for part <- @parts do %>
            <div class="bg-gray-800 rounded-lg border border-gray-700 overflow-hidden">
              <div class="bg-gray-750 px-6 py-4 border-b border-gray-700">
                <h3 class="text-xl font-semibold text-emerald-400"><%= part %></h3>
              </div>
              <div class="divide-y divide-gray-700">
                <%= for chapter <- @chapters_by_part[part] || [] do %>
                  <.link navigate={~p"/chapter/#{chapter.slug}"} class="block">
                    <div class="px-6 py-4 hover:bg-gray-750 transition-colors">
                      <div class="flex items-start">
                        <span class="text-emerald-400 font-mono text-sm mr-4 mt-1">
                          <%= String.pad_leading(to_string(chapter.number), 2, "0") %>
                        </span>
                        <div>
                          <h4 class="text-white font-medium"><%= chapter.title %></h4>
                          <p class="text-gray-400 text-sm mt-1"><%= chapter.description %></p>
                        </div>
                      </div>
                    </div>
                  </.link>
                <% end %>
              </div>
            </div>
          <% end %>
        </div>
      </main>
    </div>
    """
  end

  defp stat_card(assigns) do
    ~H"""
    <div class="bg-gray-750 rounded p-3">
      <div class="text-2xl font-bold text-white"><%= @value %></div>
      <div class="text-xs text-gray-400 uppercase tracking-wide"><%= @label %></div>
    </div>
    """
  end
end
