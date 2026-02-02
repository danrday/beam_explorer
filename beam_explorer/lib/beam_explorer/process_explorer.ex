defmodule BeamExplorer.ProcessExplorer do
  @moduledoc """
  Tools for exploring BEAM processes, demonstrating concepts from The BEAM Book.
  """

  @doc """
  Lists all processes with basic information.
  Demonstrates concepts from Chapter 3: Processes.
  """
  def list_processes do
    Process.list()
    |> Enum.map(&get_process_summary/1)
    |> Enum.sort_by(& &1.reductions, :desc)
  end

  @doc """
  Get a summary of a single process.
  """
  def get_process_summary(pid) when is_pid(pid) do
    info = Process.info(pid) || []

    %{
      pid: inspect(pid),
      registered_name: Keyword.get(info, :registered_name),
      current_function: format_mfa(Keyword.get(info, :current_function)),
      initial_call: format_mfa(Keyword.get(info, :initial_call)),
      status: Keyword.get(info, :status),
      heap_size: Keyword.get(info, :heap_size, 0),
      stack_size: Keyword.get(info, :stack_size, 0),
      total_heap_size: Keyword.get(info, :total_heap_size, 0),
      reductions: Keyword.get(info, :reductions, 0),
      message_queue_len: Keyword.get(info, :message_queue_len, 0),
      links: Keyword.get(info, :links, []) |> Enum.map(&inspect/1),
      monitors: Keyword.get(info, :monitors, []) |> length(),
      monitored_by: Keyword.get(info, :monitored_by, []) |> length()
    }
  end

  @doc """
  Get detailed process information including memory breakdown.
  """
  def get_process_details(pid) when is_pid(pid) do
    basic = get_process_summary(pid)

    # Get additional memory details
    gc_info = Process.info(pid, :garbage_collection) || {:garbage_collection, []}
    memory = Process.info(pid, :memory) || {:memory, 0}
    dictionary = Process.info(pid, :dictionary) || {:dictionary, []}
    messages = Process.info(pid, :messages) || {:messages, []}
    backtrace = Process.info(pid, :current_stacktrace) || {:current_stacktrace, []}

    Map.merge(basic, %{
      memory_bytes: elem(memory, 1),
      gc_info: format_gc_info(elem(gc_info, 1)),
      dictionary_size: elem(dictionary, 1) |> length(),
      messages: elem(messages, 1) |> Enum.take(5) |> Enum.map(&inspect/1),
      stacktrace: elem(backtrace, 1) |> format_stacktrace()
    })
  end

  @doc """
  Spawn a demo process that we can inspect.
  Returns the pid of the spawned process.
  """
  def spawn_demo_process(name \\ :demo_process) do
    pid =
      spawn(fn ->
        # Create some heap data
        data = Enum.to_list(1..100)
        recursive_loop(data, 0)
      end)

    Process.register(pid, name)
    pid
  end

  defp recursive_loop(data, count) do
    receive do
      :stop ->
        :ok

      {:ping, from} ->
        send(from, {:pong, count})
        recursive_loop(data, count + 1)

      {:get_data, from} ->
        send(from, {:data, data})
        recursive_loop(data, count)

      {:set_data, new_data} ->
        # This will trigger GC as we replace data
        recursive_loop(new_data, count)
    after
      5000 ->
        # Keep alive with some computation to show reductions
        _ = Enum.sum(data)
        recursive_loop(data, count + 1)
    end
  end

  @doc """
  Get system-wide BEAM statistics.
  """
  def system_info do
    %{
      process_count: :erlang.system_info(:process_count),
      process_limit: :erlang.system_info(:process_limit),
      atom_count: :erlang.system_info(:atom_count),
      atom_limit: :erlang.system_info(:atom_limit),
      port_count: :erlang.system_info(:port_count),
      port_limit: :erlang.system_info(:port_limit),
      ets_count: :erlang.system_info(:ets_count),
      ets_limit: :erlang.system_info(:ets_limit),
      schedulers: :erlang.system_info(:schedulers),
      schedulers_online: :erlang.system_info(:schedulers_online),
      otp_release: :erlang.system_info(:otp_release) |> to_string(),
      wordsize: :erlang.system_info(:wordsize) * 8,
      memory: get_memory_info()
    }
  end

  @doc """
  Get memory allocation breakdown.
  """
  def get_memory_info do
    :erlang.memory()
    |> Enum.map(fn {key, bytes} ->
      {key, format_bytes(bytes)}
    end)
    |> Map.new()
  end

  @doc """
  Demonstrate message passing by sending messages to a process.
  """
  def send_message(pid, message) when is_pid(pid) do
    send(pid, message)
    :ok
  end

  @doc """
  Get scheduler utilization.
  """
  def scheduler_utilization do
    # Enable scheduler wall time if not already
    :erlang.system_flag(:scheduler_wall_time, true)

    # Get initial sample
    sample1 = :erlang.statistics(:scheduler_wall_time_all)
    Process.sleep(100)
    sample2 = :erlang.statistics(:scheduler_wall_time_all)

    Enum.zip(sample1, sample2)
    |> Enum.map(fn {{id, a1, t1}, {id, a2, t2}} ->
      utilization = if t2 - t1 > 0, do: (a2 - a1) / (t2 - t1) * 100, else: 0.0
      %{scheduler: id, utilization: Float.round(utilization, 2)}
    end)
  end

  # Helpers

  defp format_mfa(nil), do: "N/A"
  defp format_mfa({m, f, a}), do: "#{m}.#{f}/#{a}"

  defp format_gc_info(gc_info) do
    %{
      minor_gcs: Keyword.get(gc_info, :minor_gcs, 0),
      fullsweep_after: Keyword.get(gc_info, :fullsweep_after, 0),
      min_heap_size: Keyword.get(gc_info, :min_heap_size, 0)
    }
  end

  defp format_stacktrace(stacktrace) do
    Enum.take(stacktrace, 10)
    |> Enum.map(fn
      {mod, fun, arity, location} ->
        file = Keyword.get(location, :file, "?") |> to_string()
        line = Keyword.get(location, :line, 0)
        "#{mod}.#{fun}/#{arity} (#{file}:#{line})"

      other ->
        inspect(other)
    end)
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
