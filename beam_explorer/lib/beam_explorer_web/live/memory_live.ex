defmodule BeamExplorerWeb.MemoryLive do
  use BeamExplorerWeb, :live_view


  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      :timer.send_interval(1000, self(), :refresh)
    end

    {:ok, assign(socket, page_title: "Memory Inspector", memory: get_memory_data())}
  end

  @impl true
  def handle_info(:refresh, socket) do
    {:noreply, assign(socket, memory: get_memory_data())}
  end

  defp get_memory_data do
    raw = :erlang.memory()

    %{
      total: Keyword.get(raw, :total, 0),
      processes: Keyword.get(raw, :processes, 0),
      processes_used: Keyword.get(raw, :processes_used, 0),
      system: Keyword.get(raw, :system, 0),
      atom: Keyword.get(raw, :atom, 0),
      atom_used: Keyword.get(raw, :atom_used, 0),
      binary: Keyword.get(raw, :binary, 0),
      code: Keyword.get(raw, :code, 0),
      ets: Keyword.get(raw, :ets, 0)
    }
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-900 text-gray-100">
      <header class="bg-gray-800 border-b border-gray-700">
        <div class="max-w-7xl mx-auto px-4 py-4">
          <div class="flex items-center gap-4">
            <.link navigate={~p"/"} class="text-gray-400 hover:text-white">
              &larr; Back
            </.link>
            <h1 class="text-2xl font-bold text-emerald-400">Memory Inspector</h1>
          </div>
        </div>
      </header>

      <main class="max-w-7xl mx-auto px-4 py-6">
        <div class="bg-gray-800 rounded-lg p-6 mb-6 border border-gray-700">
          <h2 class="text-lg font-semibold text-emerald-400 mb-4">Total Memory Usage</h2>
          <div class="text-4xl font-bold text-white mb-2"><%= format_bytes(@memory.total) %></div>
          <p class="text-gray-400 text-sm">
            Memory allocated by the Erlang emulator
          </p>
        </div>

        <div class="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
          <.memory_card
            title="Process Memory"
            value={@memory.processes}
            used={@memory.processes_used}
            description="Memory allocated for Erlang processes (heap + stack + PCB)"
            color="emerald"
          />

          <.memory_card
            title="System Memory"
            value={@memory.system}
            description="Memory allocated for system use (tables, code, etc.)"
            color="blue"
          />

          <.memory_card
            title="Atom Memory"
            value={@memory.atom}
            used={@memory.atom_used}
            description="Memory for the atom table"
            color="purple"
          />

          <.memory_card
            title="Binary Memory"
            value={@memory.binary}
            description="Memory for off-heap binaries (> 64 bytes)"
            color="orange"
          />

          <.memory_card
            title="Code Memory"
            value={@memory.code}
            description="Memory for loaded BEAM code"
            color="pink"
          />

          <.memory_card
            title="ETS Memory"
            value={@memory.ets}
            description="Memory for Erlang Term Storage tables"
            color="yellow"
          />
        </div>

        <div class="mt-8 bg-gray-800 rounded-lg p-6 border border-gray-700">
          <h2 class="text-lg font-semibold text-emerald-400 mb-4">Memory Concepts from The BEAM Book</h2>

          <div class="prose prose-invert max-w-none text-gray-300">
            <h3 class="text-white">Process Memory Layout</h3>
            <p>
              Each Erlang process has its own private memory area containing:
            </p>
            <ul>
              <li><strong>Heap</strong> - Where terms (data) are stored</li>
              <li><strong>Stack</strong> - For function call frames and local variables</li>
              <li><strong>Mailbox</strong> - Queue for received messages</li>
              <li><strong>PCB (Process Control Block)</strong> - Process metadata</li>
            </ul>

            <h3 class="text-white">Garbage Collection</h3>
            <p>
              BEAM uses a generational, copying garbage collector that runs per-process.
              This means GC pauses only affect individual processes, not the whole system.
              The collector divides data into "young" and "old" generations.
            </p>

            <h3 class="text-white">Binaries</h3>
            <p>
              Small binaries (≤ 64 bytes) are stored on the process heap.
              Larger binaries are stored in a shared heap and reference-counted,
              allowing efficient sharing between processes without copying.
            </p>
          </div>
        </div>
      </main>
    </div>
    """
  end

  defp memory_card(assigns) do
    assigns = assign_new(assigns, :used, fn -> nil end)

    color_classes =
      case assigns.color do
        "emerald" -> "border-emerald-500 text-emerald-400"
        "blue" -> "border-blue-500 text-blue-400"
        "purple" -> "border-purple-500 text-purple-400"
        "orange" -> "border-orange-500 text-orange-400"
        "pink" -> "border-pink-500 text-pink-400"
        "yellow" -> "border-yellow-500 text-yellow-400"
        _ -> "border-gray-500 text-gray-400"
      end

    assigns = assign(assigns, :color_classes, color_classes)

    ~H"""
    <div class={"bg-gray-800 rounded-lg p-6 border-l-4 #{@color_classes}"}>
      <h3 class={"text-lg font-semibold #{@color_classes} mb-2"}><%= @title %></h3>
      <div class="text-2xl font-bold text-white mb-1"><%= format_bytes(@value) %></div>
      <%= if @used do %>
        <div class="text-sm text-gray-400 mb-2">
          Used: <%= format_bytes(@used) %>
          (<%= Float.round(@used / max(@value, 1) * 100, 1) %>%)
        </div>
      <% end %>
      <p class="text-sm text-gray-400"><%= @description %></p>
    </div>
    """
  end

  defp format_bytes(bytes) when bytes >= 1_073_741_824 do
    "#{Float.round(bytes / 1_073_741_824, 2)} GB"
  end

  defp format_bytes(bytes) when bytes >= 1_048_576 do
    "#{Float.round(bytes / 1_048_576, 2)} MB"
  end

  defp format_bytes(bytes) when bytes >= 1024 do
    "#{Float.round(bytes / 1024, 2)} KB"
  end

  defp format_bytes(bytes), do: "#{bytes} B"
end
