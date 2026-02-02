defmodule BeamExplorerWeb.ProcessExplorerLive do
  use BeamExplorerWeb, :live_view

  alias BeamExplorer.ProcessExplorer

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      :timer.send_interval(2000, self(), :refresh)
    end

    processes = ProcessExplorer.list_processes()
    system_info = ProcessExplorer.system_info()

    {:ok,
     assign(socket,
       page_title: "Process Explorer",
       processes: processes,
       system_info: system_info,
       selected_pid: nil,
       selected_process: nil,
       sort_by: :reductions,
       sort_dir: :desc,
       filter: "",
       demo_pid: nil
     )}
  end

  @impl true
  def handle_info(:refresh, socket) do
    processes =
      ProcessExplorer.list_processes()
      |> filter_processes(socket.assigns.filter)
      |> sort_processes(socket.assigns.sort_by, socket.assigns.sort_dir)

    system_info = ProcessExplorer.system_info()

    selected_process =
      if socket.assigns.selected_pid do
        try do
          pid = socket.assigns.selected_pid
          ProcessExplorer.get_process_details(pid)
        rescue
          _ -> nil
        end
      end

    {:noreply,
     assign(socket,
       processes: processes,
       system_info: system_info,
       selected_process: selected_process
     )}
  end

  @impl true
  def handle_event("select_process", %{"pid" => pid_string}, socket) do
    pid = string_to_pid(pid_string)
    process_details = ProcessExplorer.get_process_details(pid)

    {:noreply,
     assign(socket,
       selected_pid: pid,
       selected_process: process_details
     )}
  end

  def handle_event("close_details", _, socket) do
    {:noreply, assign(socket, selected_pid: nil, selected_process: nil)}
  end

  def handle_event("sort", %{"by" => field}, socket) do
    field = String.to_existing_atom(field)

    {sort_by, sort_dir} =
      if socket.assigns.sort_by == field do
        {field, toggle_sort_dir(socket.assigns.sort_dir)}
      else
        {field, :desc}
      end

    processes =
      socket.assigns.processes
      |> sort_processes(sort_by, sort_dir)

    {:noreply, assign(socket, sort_by: sort_by, sort_dir: sort_dir, processes: processes)}
  end

  def handle_event("filter", %{"filter" => filter}, socket) do
    processes =
      ProcessExplorer.list_processes()
      |> filter_processes(filter)
      |> sort_processes(socket.assigns.sort_by, socket.assigns.sort_dir)

    {:noreply, assign(socket, filter: filter, processes: processes)}
  end

  def handle_event("spawn_demo", _, socket) do
    demo_name = :"demo_#{:rand.uniform(1000)}"
    pid = ProcessExplorer.spawn_demo_process(demo_name)
    IO.inspect(pid, label: "Spawned demo process")

    {:noreply, assign(socket, demo_pid: pid)}
  end

  def handle_event("ping_demo", _, socket) do
    if socket.assigns.demo_pid do
      send(socket.assigns.demo_pid, {:ping, self()})
      IO.inspect(:ping_sent, label: "Ping sent to demo process")
    end

    {:noreply, socket}
  end

  def handle_event("stop_demo", _, socket) do
    if socket.assigns.demo_pid do
      send(socket.assigns.demo_pid, :stop)
      IO.inspect(:stop_sent, label: "Stop sent to demo process")
    end

    {:noreply, assign(socket, demo_pid: nil)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-900 text-gray-100">
      <header class="bg-gray-800 border-b border-gray-700">
        <div class="max-w-7xl mx-auto px-4 py-4">
          <div class="flex items-center justify-between">
            <div class="flex items-center gap-4">
              <.link navigate={~p"/"} class="text-gray-400 hover:text-white">
                &larr; Back
              </.link>
              <h1 class="text-2xl font-bold text-emerald-400">Process Explorer</h1>
            </div>
            <div class="text-sm text-gray-400">
              <%= @system_info.process_count %> / <%= @system_info.process_limit %> processes
            </div>
          </div>
        </div>
      </header>

      <main class="max-w-7xl mx-auto px-4 py-6">
        <!-- Demo Controls -->
        <div class="bg-gray-800 rounded-lg p-4 mb-6 border border-gray-700">
          <h3 class="text-sm font-semibold text-emerald-400 mb-3">Demo Process Controls</h3>
          <p class="text-sm text-gray-400 mb-3">
            Spawn a demo process to observe process behavior, memory allocation, and message passing.
          </p>
          <div class="flex gap-3">
            <button
              phx-click="spawn_demo"
              class="px-4 py-2 bg-emerald-600 hover:bg-emerald-700 rounded text-sm font-medium"
            >
              Spawn Demo Process
            </button>
            <%= if @demo_pid do %>
              <button
                phx-click="ping_demo"
                class="px-4 py-2 bg-blue-600 hover:bg-blue-700 rounded text-sm font-medium"
              >
                Send Ping
              </button>
              <button
                phx-click="stop_demo"
                class="px-4 py-2 bg-red-600 hover:bg-red-700 rounded text-sm font-medium"
              >
                Stop Process
              </button>
              <span class="text-sm text-gray-400 self-center">
                PID: <%= inspect(@demo_pid) %>
              </span>
            <% end %>
          </div>
        </div>

        <!-- Filter -->
        <div class="mb-4">
          <input
            type="text"
            placeholder="Filter by name or function..."
            value={@filter}
            phx-keyup="filter"
            phx-key="Enter"
            phx-change="filter"
            name="filter"
            class="w-full md:w-96 bg-gray-800 border border-gray-700 rounded px-4 py-2 text-white placeholder-gray-500 focus:outline-none focus:border-emerald-500"
          />
        </div>

        <div class="flex gap-6">
          <!-- Process List -->
          <div class="flex-1 overflow-hidden">
            <div class="bg-gray-800 rounded-lg border border-gray-700 overflow-hidden">
              <table class="w-full text-sm">
                <thead class="bg-gray-750">
                  <tr>
                    <th class="px-4 py-3 text-left">
                      <button phx-click="sort" phx-value-by="registered_name" class="hover:text-emerald-400">
                        Name <%= sort_indicator(@sort_by, @sort_dir, :registered_name) %>
                      </button>
                    </th>
                    <th class="px-4 py-3 text-left">Function</th>
                    <th class="px-4 py-3 text-right">
                      <button phx-click="sort" phx-value-by="reductions" class="hover:text-emerald-400">
                        Reds <%= sort_indicator(@sort_by, @sort_dir, :reductions) %>
                      </button>
                    </th>
                    <th class="px-4 py-3 text-right">
                      <button phx-click="sort" phx-value-by="heap_size" class="hover:text-emerald-400">
                        Heap <%= sort_indicator(@sort_by, @sort_dir, :heap_size) %>
                      </button>
                    </th>
                    <th class="px-4 py-3 text-right">
                      <button phx-click="sort" phx-value-by="message_queue_len" class="hover:text-emerald-400">
                        MQ <%= sort_indicator(@sort_by, @sort_dir, :message_queue_len) %>
                      </button>
                    </th>
                    <th class="px-4 py-3 text-center">Status</th>
                  </tr>
                </thead>
                <tbody class="divide-y divide-gray-700">
                  <%= for process <- Enum.take(@processes, 50) do %>
                    <tr
                      phx-click="select_process"
                      phx-value-pid={process.pid}
                      class={"cursor-pointer hover:bg-gray-750 #{if @selected_process && @selected_process.pid == process.pid, do: "bg-gray-750"}"}
                    >
                      <td class="px-4 py-2 font-mono text-xs">
                        <%= process.registered_name || process.pid %>
                      </td>
                      <td class="px-4 py-2 text-gray-400 truncate max-w-xs" title={process.current_function}>
                        <%= process.current_function %>
                      </td>
                      <td class="px-4 py-2 text-right font-mono text-xs">
                        <%= format_number(process.reductions) %>
                      </td>
                      <td class="px-4 py-2 text-right font-mono text-xs">
                        <%= format_words(process.heap_size) %>
                      </td>
                      <td class="px-4 py-2 text-right font-mono text-xs">
                        <span class={if process.message_queue_len > 0, do: "text-yellow-400"}>
                          <%= process.message_queue_len %>
                        </span>
                      </td>
                      <td class="px-4 py-2 text-center">
                        <.status_badge status={process.status} />
                      </td>
                    </tr>
                  <% end %>
                </tbody>
              </table>
            </div>
          </div>

          <!-- Process Details Panel -->
          <%= if @selected_process do %>
            <div class="w-96 bg-gray-800 rounded-lg border border-gray-700 p-4 h-fit">
              <div class="flex justify-between items-start mb-4">
                <h3 class="text-lg font-semibold text-emerald-400">Process Details</h3>
                <button phx-click="close_details" class="text-gray-400 hover:text-white">&times;</button>
              </div>

              <div class="space-y-4">
                <.detail_item label="PID" value={@selected_process.pid} />
                <.detail_item label="Registered Name" value={@selected_process.registered_name || "—"} />
                <.detail_item label="Status" value={@selected_process.status} />
                <.detail_item label="Current Function" value={@selected_process.current_function} />
                <.detail_item label="Initial Call" value={@selected_process.initial_call} />

                <div class="border-t border-gray-700 pt-4">
                  <h4 class="text-sm font-semibold text-gray-400 mb-2">Memory</h4>
                  <div class="grid grid-cols-2 gap-2 text-xs">
                    <div class="bg-gray-750 p-2 rounded">
                      <div class="text-gray-400">Heap Size</div>
                      <div class="font-mono"><%= format_words(@selected_process.heap_size) %></div>
                    </div>
                    <div class="bg-gray-750 p-2 rounded">
                      <div class="text-gray-400">Stack Size</div>
                      <div class="font-mono"><%= format_words(@selected_process.stack_size) %></div>
                    </div>
                    <div class="bg-gray-750 p-2 rounded">
                      <div class="text-gray-400">Total Heap</div>
                      <div class="font-mono"><%= format_words(@selected_process.total_heap_size) %></div>
                    </div>
                    <div class="bg-gray-750 p-2 rounded">
                      <div class="text-gray-400">Memory</div>
                      <div class="font-mono"><%= format_bytes(@selected_process.memory_bytes) %></div>
                    </div>
                  </div>
                </div>

                <div class="border-t border-gray-700 pt-4">
                  <h4 class="text-sm font-semibold text-gray-400 mb-2">Execution</h4>
                  <div class="grid grid-cols-2 gap-2 text-xs">
                    <div class="bg-gray-750 p-2 rounded">
                      <div class="text-gray-400">Reductions</div>
                      <div class="font-mono"><%= format_number(@selected_process.reductions) %></div>
                    </div>
                    <div class="bg-gray-750 p-2 rounded">
                      <div class="text-gray-400">Message Queue</div>
                      <div class="font-mono"><%= @selected_process.message_queue_len %></div>
                    </div>
                  </div>
                </div>

                <div class="border-t border-gray-700 pt-4">
                  <h4 class="text-sm font-semibold text-gray-400 mb-2">GC Info</h4>
                  <div class="text-xs space-y-1">
                    <div class="flex justify-between">
                      <span class="text-gray-400">Minor GCs:</span>
                      <span class="font-mono"><%= @selected_process.gc_info.minor_gcs %></span>
                    </div>
                    <div class="flex justify-between">
                      <span class="text-gray-400">Fullsweep After:</span>
                      <span class="font-mono"><%= @selected_process.gc_info.fullsweep_after %></span>
                    </div>
                  </div>
                </div>

                <%= if @selected_process.stacktrace != [] do %>
                  <div class="border-t border-gray-700 pt-4">
                    <h4 class="text-sm font-semibold text-gray-400 mb-2">Stack Trace</h4>
                    <div class="text-xs font-mono space-y-1 text-gray-400 overflow-x-auto">
                      <%= for frame <- @selected_process.stacktrace do %>
                        <div class="truncate" title={frame}><%= frame %></div>
                      <% end %>
                    </div>
                  </div>
                <% end %>

                <%= if @selected_process.links != [] do %>
                  <div class="border-t border-gray-700 pt-4">
                    <h4 class="text-sm font-semibold text-gray-400 mb-2">Links</h4>
                    <div class="text-xs font-mono space-y-1">
                      <%= for link <- @selected_process.links do %>
                        <div class="text-blue-400"><%= link %></div>
                      <% end %>
                    </div>
                  </div>
                <% end %>
              </div>
            </div>
          <% end %>
        </div>
      </main>
    </div>
    """
  end

  defp status_badge(assigns) do
    color =
      case assigns.status do
        :running -> "bg-green-500"
        :waiting -> "bg-blue-500"
        :suspended -> "bg-yellow-500"
        _ -> "bg-gray-500"
      end

    assigns = assign(assigns, :color, color)

    ~H"""
    <span class={"inline-block w-2 h-2 rounded-full #{@color}"} title={to_string(@status)}></span>
    """
  end

  defp detail_item(assigns) do
    ~H"""
    <div>
      <div class="text-xs text-gray-400 uppercase tracking-wide"><%= @label %></div>
      <div class="font-mono text-sm truncate" title={to_string(@value)}><%= @value %></div>
    </div>
    """
  end

  defp sort_indicator(current, dir, field) do
    if current == field do
      if dir == :asc, do: "↑", else: "↓"
    else
      ""
    end
  end

  defp toggle_sort_dir(:asc), do: :desc
  defp toggle_sort_dir(:desc), do: :asc

  defp filter_processes(processes, ""), do: processes

  defp filter_processes(processes, filter) do
    filter = String.downcase(filter)

    Enum.filter(processes, fn p ->
      name = (p.registered_name && to_string(p.registered_name)) || ""
      func = p.current_function || ""

      String.contains?(String.downcase(name), filter) ||
        String.contains?(String.downcase(func), filter) ||
        String.contains?(String.downcase(p.pid), filter)
    end)
  end

  defp sort_processes(processes, field, :asc) do
    Enum.sort_by(processes, &Map.get(&1, field))
  end

  defp sort_processes(processes, field, :desc) do
    Enum.sort_by(processes, &Map.get(&1, field), :desc)
  end

  defp string_to_pid(pid_string) do
    # Remove the leading "<" and trailing ">" if present
    pid_string
    |> String.trim_leading("#PID")
    |> String.trim_leading("<")
    |> String.trim_trailing(">")
    |> then(&:erlang.list_to_pid(~c"<#{&1}>"))
  end

  defp format_number(n) when n >= 1_000_000, do: "#{Float.round(n / 1_000_000, 1)}M"
  defp format_number(n) when n >= 1_000, do: "#{Float.round(n / 1_000, 1)}K"
  defp format_number(n), do: to_string(n)

  defp format_words(words) do
    bytes = words * :erlang.system_info(:wordsize)
    format_bytes(bytes)
  end

  defp format_bytes(bytes) when bytes >= 1_048_576, do: "#{Float.round(bytes / 1_048_576, 2)} MB"
  defp format_bytes(bytes) when bytes >= 1024, do: "#{Float.round(bytes / 1024, 2)} KB"
  defp format_bytes(bytes), do: "#{bytes} B"
end
