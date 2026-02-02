defmodule BeamExplorer.TableOfContents do
  @moduledoc """
  Table of contents for "The BEAM Book: Understanding the Erlang Runtime System"
  by Erik Stenman.
  """

  defmodule Chapter do
    defstruct [:id, :number, :title, :slug, :file, :description, :part]
  end

  @part_1_understanding "Understanding ERTS"
  @part_2_running "Running ERTS"
  # Future: @appendices "Appendices"

  def chapters do
    [
      # Part I: Understanding ERTS
      %Chapter{
        id: "introduction",
        number: 1,
        title: "Introducing the Erlang Runtime System",
        slug: "introduction",
        file: "introduction.asciidoc",
        part: @part_1_understanding,
        description: "Overview of ERTS, BEAM, nodes, and the execution stack"
      },
      %Chapter{
        id: "compiler",
        number: 2,
        title: "The Erlang Compiler",
        slug: "compiler",
        file: "compiler.asciidoc",
        part: @part_1_understanding,
        description: "How Erlang/Elixir code is compiled to BEAM bytecode"
      },
      %Chapter{
        id: "processes",
        number: 3,
        title: "Processes",
        slug: "processes",
        file: "processes.asciidoc",
        part: @part_1_understanding,
        description: "Lightweight processes, PCB, memory layout, and message passing"
      },
      %Chapter{
        id: "type_system",
        number: 4,
        title: "The Erlang Type System and Tags",
        slug: "type-system",
        file: "type_system.asciidoc",
        part: @part_1_understanding,
        description: "Dynamic typing, tagging scheme, and data representation"
      },
      %Chapter{
        id: "beam",
        number: 5,
        title: "The BEAM Virtual Machine",
        slug: "beam",
        file: "beam.asciidoc",
        part: @part_1_understanding,
        description: "BEAM architecture, registers, and instruction execution"
      },
      %Chapter{
        id: "beam_modules",
        number: 6,
        title: "BEAM Modules",
        slug: "beam-modules",
        file: "beam_modules.asciidoc",
        part: @part_1_understanding,
        description: "Module structure, atoms, and code representation"
      },
      %Chapter{
        id: "beam_instructions",
        number: 7,
        title: "BEAM Instructions",
        slug: "beam-instructions",
        file: "beam_instructions.asciidoc",
        part: @part_1_understanding,
        description: "Generic and specific BEAM instruction sets"
      },
      %Chapter{
        id: "calls",
        number: 8,
        title: "Calls, Closures, andடhe Call Stack",
        slug: "calls",
        file: "calls.asciidoc",
        part: @part_1_understanding,
        description: "Function calls, closures, and stack management"
      },
      %Chapter{
        id: "beam_loader",
        number: 9,
        title: "The BEAM Loader",
        slug: "beam-loader",
        file: "beam_loader.asciidoc",
        part: @part_1_understanding,
        description: "Loading and transforming BEAM code"
      },
      %Chapter{
        id: "scheduling",
        number: 10,
        title: "Scheduling",
        slug: "scheduling",
        file: "scheduling.asciidoc",
        part: @part_1_understanding,
        description: "Process scheduling, run queues, and reductions"
      },
      %Chapter{
        id: "memory",
        number: 11,
        title: "Memory Management",
        slug: "memory",
        file: "memory.asciidoc",
        part: @part_1_understanding,
        description: "Process memory, heap, stack, and allocators"
      },
      %Chapter{
        id: "gc",
        number: 12,
        title: "Garbage Collection",
        slug: "gc",
        file: "gc.asciidoc",
        part: @part_1_understanding,
        description: "Generational garbage collection and memory reclamation"
      },
      %Chapter{
        id: "io",
        number: 13,
        title: "I/O, Ports, and Networking",
        slug: "io",
        file: "io.asciidoc",
        part: @part_1_understanding,
        description: "Ports, async I/O, and network programming"
      },
      %Chapter{
        id: "distribution",
        number: 14,
        title: "Distribution",
        slug: "distribution",
        file: "distribution.asciidoc",
        part: @part_1_understanding,
        description: "Distributed Erlang, node connections, and clustering"
      },
      %Chapter{
        id: "c",
        number: 15,
        title: "C Integration: NIFs and Drivers",
        slug: "c-integration",
        file: "c.asciidoc",
        part: @part_1_understanding,
        description: "Native Implemented Functions and port drivers"
      },

      # Part II: Running ERTS
      %Chapter{
        id: "ops",
        number: 16,
        title: "Operations",
        slug: "ops",
        file: "ops.asciidoc",
        part: @part_2_running,
        description: "Running and configuring the runtime system"
      },
      %Chapter{
        id: "debugging",
        number: 17,
        title: "Debugging",
        slug: "debugging",
        file: "debugging.asciidoc",
        part: @part_2_running,
        description: "Debugging techniques and crash dump analysis"
      },
      %Chapter{
        id: "tracing",
        number: 18,
        title: "Tracing",
        slug: "tracing",
        file: "tracing.asciidoc",
        part: @part_2_running,
        description: "Tracing function calls and messages"
      },
      %Chapter{
        id: "testing",
        number: 19,
        title: "Testing",
        slug: "testing",
        file: "testing.asciidoc",
        part: @part_2_running,
        description: "Testing tools and strategies"
      },
      %Chapter{
        id: "profiling",
        number: 20,
        title: "Profiling",
        slug: "profiling",
        file: "profiling.asciidoc",
        part: @part_2_running,
        description: "Performance profiling and optimization"
      }
    ]
  end

  def parts do
    [@part_1_understanding, @part_2_running]
  end

  def chapters_by_part do
    chapters()
    |> Enum.group_by(& &1.part)
  end

  def get_chapter(slug) do
    Enum.find(chapters(), fn ch -> ch.slug == slug end)
  end

  def get_chapter_by_id(id) do
    Enum.find(chapters(), fn ch -> ch.id == id end)
  end

  def next_chapter(%Chapter{number: n}) do
    Enum.find(chapters(), fn ch -> ch.number == n + 1 end)
  end

  def prev_chapter(%Chapter{number: n}) do
    Enum.find(chapters(), fn ch -> ch.number == n - 1 end)
  end
end
