defmodule BeamExplorerWeb.ChapterLive do
  use BeamExplorerWeb, :live_view

  alias BeamExplorer.TableOfContents
  alias BeamExplorer.ProcessExplorer

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    chapter = TableOfContents.get_chapter(slug)

    if chapter do
      {:ok,
       assign(socket,
         page_title: chapter.title,
         chapter: chapter,
         next_chapter: TableOfContents.next_chapter(chapter),
         prev_chapter: TableOfContents.prev_chapter(chapter),
         demo_output: nil
       )}
    else
      {:ok, push_navigate(socket, to: ~p"/")}
    end
  end

  @impl true
  def handle_event("run_demo", %{"demo" => demo_name}, socket) do
    output = run_demo(demo_name)
    {:noreply, assign(socket, demo_output: output)}
  end

  def handle_event("clear_output", _, socket) do
    {:noreply, assign(socket, demo_output: nil)}
  end

  defp run_demo("list_processes") do
    processes = ProcessExplorer.list_processes() |> Enum.take(10)

    """
    # Listing first 10 processes by reductions:

    #{Enum.map_join(processes, "\n", fn p ->
      "#{p.pid} #{p.registered_name || "(anonymous)"} - #{p.current_function} (#{p.reductions} reds)"
    end)}
    """
  end

  defp run_demo("process_info") do
    pid = self()
    info = Process.info(pid)

    """
    # Process info for self() - #{inspect(pid)}

    Registered Name: #{Keyword.get(info, :registered_name, "none")}
    Status: #{Keyword.get(info, :status)}
    Heap Size: #{Keyword.get(info, :heap_size)} words
    Stack Size: #{Keyword.get(info, :stack_size)} words
    Reductions: #{Keyword.get(info, :reductions)}
    Message Queue: #{Keyword.get(info, :message_queue_len)} messages
    Current Function: #{inspect(Keyword.get(info, :current_function))}
    """
  end

  defp run_demo("spawn_process") do
    parent = self()

    pid =
      spawn(fn ->
        send(parent, {:spawned, self()})

        receive do
          :stop -> :ok
        after
          5000 -> :timeout
        end
      end)

    receive do
      {:spawned, ^pid} -> :ok
    after
      1000 -> :timeout
    end

    info = Process.info(pid)

    result = """
    # Spawned new process: #{inspect(pid)}

    Initial heap size: #{Keyword.get(info, :heap_size)} words (default: 233)
    Stack size: #{Keyword.get(info, :stack_size)} words
    Status: #{Keyword.get(info, :status)}

    The default heap size of 233 words allows BEAM to create
    millions of lightweight processes efficiently.
    """

    send(pid, :stop)
    result
  end

  defp run_demo("system_info") do
    """
    # BEAM System Information

    Process Count: #{:erlang.system_info(:process_count)}
    Process Limit: #{:erlang.system_info(:process_limit)}
    Atom Count: #{:erlang.system_info(:atom_count)}
    Schedulers: #{:erlang.system_info(:schedulers_online)} online / #{:erlang.system_info(:schedulers)} configured
    Word Size: #{:erlang.system_info(:wordsize) * 8} bits
    OTP Release: #{:erlang.system_info(:otp_release)}

    Memory (bytes):
      Total: #{:erlang.memory(:total)}
      Processes: #{:erlang.memory(:processes)}
      System: #{:erlang.memory(:system)}
      Atom: #{:erlang.memory(:atom)}
      Binary: #{:erlang.memory(:binary)}
      Code: #{:erlang.memory(:code)}
      ETS: #{:erlang.memory(:ets)}
    """
  end

  defp run_demo("message_passing") do
    parent = self()

    pid =
      spawn(fn ->
        receive do
          {:ping, from} ->
            send(from, :pong)
        end
      end)

    send(pid, {:ping, parent})

    result =
      receive do
        :pong -> "Received :pong from #{inspect(pid)}"
      after
        1000 -> "Timeout waiting for response"
      end

    """
    # Message Passing Demo

    1. Spawned process: #{inspect(pid)}
    2. Sent message: {:ping, #{inspect(parent)}}
    3. #{result}

    Messages are copied between process heaps (except large binaries).
    Each process has its own mailbox for receiving messages.
    """
  end

  defp run_demo(_), do: "Unknown demo"

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-900 text-gray-100">
      <header class="bg-gray-800 border-b border-gray-700">
        <div class="max-w-4xl mx-auto px-4 py-4">
          <div class="flex items-center gap-4">
            <.link navigate={~p"/"} class="text-gray-400 hover:text-white">
              &larr; Contents
            </.link>
            <span class="text-gray-600">|</span>
            <span class="text-emerald-400 font-mono">Chapter <%= @chapter.number %></span>
          </div>
        </div>
      </header>

      <main class="max-w-4xl mx-auto px-4 py-8">
        <article>
          <h1 class="text-3xl font-bold text-white mb-4"><%= @chapter.title %></h1>
          <p class="text-lg text-gray-400 mb-8"><%= @chapter.description %></p>

          <!-- Chapter content based on chapter ID -->
          <%= render_chapter_content(assigns) %>

          <!-- Demo Output -->
          <%= if @demo_output do %>
            <div class="mt-8 bg-gray-800 rounded-lg border border-gray-700 overflow-hidden">
              <div class="flex justify-between items-center px-4 py-2 bg-gray-750 border-b border-gray-700">
                <span class="text-sm text-emerald-400 font-mono">Output</span>
                <button phx-click="clear_output" class="text-gray-400 hover:text-white text-sm">
                  Clear
                </button>
              </div>
              <pre class="p-4 text-sm text-gray-300 overflow-x-auto"><%= @demo_output %></pre>
            </div>
          <% end %>
        </article>

        <!-- Navigation -->
        <nav class="mt-12 pt-8 border-t border-gray-700 flex justify-between">
          <%= if @prev_chapter do %>
            <.link navigate={~p"/chapter/#{@prev_chapter.slug}"} class="text-emerald-400 hover:text-emerald-300">
              &larr; <%= @prev_chapter.title %>
            </.link>
          <% else %>
            <span></span>
          <% end %>

          <%= if @next_chapter do %>
            <.link navigate={~p"/chapter/#{@next_chapter.slug}"} class="text-emerald-400 hover:text-emerald-300">
              <%= @next_chapter.title %> &rarr;
            </.link>
          <% end %>
        </nav>
      </main>
    </div>
    """
  end

  defp render_chapter_content(%{chapter: %{id: "introduction"}} = assigns) do
    ~H"""
    <div class="prose prose-invert max-w-none">
      <h2>What is ERTS?</h2>
      <p>
        The Erlang RunTime System (ERTS) is a complex system with many interdependent components.
        It is written in C in a very portable way so that it can run on anything from a
        gum stick computer to the largest multicore system with terabytes of memory.
      </p>

      <p>
        On top of ERTS runs the BEAM virtual machine, which executes compiled Erlang and Elixir code.
        BEAM stands for Björn's Erlang Abstract Machine (originally Bogdan's).
      </p>

      <h2>The ERTS Stack</h2>
      <p>Your application runs on several layers:</p>

      <div class="bg-gray-800 p-4 rounded-lg font-mono text-sm not-prose my-4">
        <div class="text-center space-y-1">
          <div class="bg-emerald-900 p-2 rounded">Your Application</div>
          <div class="bg-emerald-800 p-2 rounded">Elixir / Erlang</div>
          <div class="bg-emerald-700 p-2 rounded">OTP Libraries</div>
          <div class="bg-emerald-600 p-2 rounded">BEAM Virtual Machine</div>
          <div class="bg-emerald-500 p-2 rounded text-gray-900">ERTS (Runtime System)</div>
          <div class="bg-gray-600 p-2 rounded">Operating System</div>
          <div class="bg-gray-700 p-2 rounded">Hardware</div>
        </div>
      </div>

      <h2>Interactive Demos</h2>
      <p>Try these demos to explore ERTS concepts:</p>
    </div>

    <div class="grid md:grid-cols-2 gap-4 my-6 not-prose">
      <button
        phx-click="run_demo"
        phx-value-demo="system_info"
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">System Info</h3>
        <p class="text-sm text-gray-400">View current BEAM system information</p>
      </button>

      <button
        phx-click="run_demo"
        phx-value-demo="list_processes"
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">List Processes</h3>
        <p class="text-sm text-gray-400">See running processes sorted by reductions</p>
      </button>
    </div>

    <div class="prose prose-invert max-w-none">
      <h2>Key Concepts</h2>

      <h3>Erlang Node</h3>
      <p>
        When you start an Erlang or Elixir system, you get an OS process running the
        Erlang Runtime System, and inside that OS process, the BEAM VM is executing
        a number of Erlang processes. Such a running instance is referred to as an
        <strong>Erlang node</strong>.
      </p>

      <h3>Processes</h3>
      <p>
        An Erlang process is similar to an OS process: it has its own private memory
        (mailbox, heap, stack) and a process control block (PCB). Unlike threads,
        processes share no memory and communicate only via messages.
      </p>

      <h3>Scheduling</h3>
      <p>
        The scheduler picks processes from a ready queue and gives each a time slice
        to execute. BEAM is preemptive - it will interrupt a running process when its
        time slice is used up, measured in <strong>reductions</strong> (roughly, function calls).
      </p>
    </div>
    """
  end

  defp render_chapter_content(%{chapter: %{id: "processes"}} = assigns) do
    ~H"""
    <div class="prose prose-invert max-w-none">
      <h2>Lightweight Processes</h2>
      <p>
        The concept of lightweight processes is the essence of Erlang and the BEAM.
        Understanding how processes work is key to understanding the BEAM itself.
      </p>

      <p>
        An Erlang process has its own address space, communicates with other processes
        through signals and messages, and is controlled by a preemptive scheduler.
      </p>

      <h2>Process Memory</h2>
      <p>Each process has:</p>
      <ul>
        <li><strong>Heap</strong> - Where data terms are stored</li>
        <li><strong>Stack</strong> - For function call frames</li>
        <li><strong>Mailbox</strong> - Queue for incoming messages</li>
        <li><strong>PCB</strong> - Process Control Block with metadata</li>
      </ul>

      <h2>Interactive Demos</h2>
    </div>

    <div class="grid md:grid-cols-2 gap-4 my-6 not-prose">
      <button
        phx-click="run_demo"
        phx-value-demo="process_info"
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">Process Info</h3>
        <p class="text-sm text-gray-400">Inspect the current process (self())</p>
      </button>

      <button
        phx-click="run_demo"
        phx-value-demo="spawn_process"
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">Spawn Process</h3>
        <p class="text-sm text-gray-400">Create a new process and inspect it</p>
      </button>

      <button
        phx-click="run_demo"
        phx-value-demo="message_passing"
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">Message Passing</h3>
        <p class="text-sm text-gray-400">Demo send/receive between processes</p>
      </button>

      <.link
        navigate={~p"/explore/processes"}
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors block"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">Process Explorer</h3>
        <p class="text-sm text-gray-400">Interactive process inspection tool</p>
      </.link>
    </div>

    <div class="prose prose-invert max-w-none">
      <h2>Process Information</h2>
      <p>
        You can inspect any process using <code>Process.info/1</code> or the Erlang
        function <code>erlang:process_info/1</code>. Key fields include:
      </p>

      <ul>
        <li><code>heap_size</code> - Current heap size in words</li>
        <li><code>stack_size</code> - Current stack size in words</li>
        <li><code>reductions</code> - Number of reductions executed</li>
        <li><code>message_queue_len</code> - Messages waiting in mailbox</li>
        <li><code>status</code> - running, waiting, suspended, etc.</li>
      </ul>

      <h2>Default Heap Size</h2>
      <p>
        New processes start with a default heap size of <strong>233 words</strong>.
        This small initial size allows BEAM to efficiently create millions of processes.
        The heap grows automatically as needed through garbage collection.
      </p>
    </div>
    """
  end

  defp render_chapter_content(assigns) do
    ~H"""
    <div class="prose prose-invert max-w-none">
      <div class="bg-gray-800 rounded-lg p-6 border border-gray-700">
        <p class="text-gray-400">
          This chapter's interactive content is coming soon.
          In the meantime, you can explore the concepts using the tools below.
        </p>
      </div>
    </div>

    <div class="grid md:grid-cols-2 gap-4 my-6">
      <.link
        navigate={~p"/explore/processes"}
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors block"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">Process Explorer</h3>
        <p class="text-sm text-gray-400">Inspect running processes</p>
      </.link>

      <.link
        navigate={~p"/explore/memory"}
        class="bg-gray-800 p-4 rounded-lg border border-gray-700 hover:border-emerald-500 text-left transition-colors block"
      >
        <h3 class="text-emerald-400 font-semibold mb-2">Memory Inspector</h3>
        <p class="text-sm text-gray-400">View memory allocation</p>
      </.link>
    </div>
    """
  end
end
