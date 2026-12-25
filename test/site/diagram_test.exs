defmodule Site.DiagramTest do
  use ExUnit.Case, async: true

  alias Site.Diagram

  @css File.read!("assets/css/site.css")

  defp svg(source) do
    assert {:ok, html} = Diagram.render(source)
    html
  end

  # A flowchart too wide for a phone comes out twice: as written, then in one column.
  defp wide(html), do: html |> String.split(~s(<svg class="d-narrow")) |> hd()
  defp narrow(html), do: html |> String.split(~s(<svg class="d-narrow")) |> Enum.at(1)

  defp count(html, pattern), do: length(Regex.scan(pattern, html))

  defp size(html) do
    [_, w, h] = Regex.run(~r/<svg [^>]*width="([\d.]+)" height="([\d.]+)"/, html)
    {elem(Float.parse(w), 0), elem(Float.parse(h), 0)}
  end

  describe "what comes out" do
    test "one figure holding one svg, sized, with a text alternative" do
      html = svg("graph TD\n  A[Client] -->|TLS| B[Server]")

      assert html =~
               ~r{\A<figure class="diagram"><svg viewBox="0 0 [\d.]+ [\d.]+" width="[\d.]+" height="[\d.]+" role="img" aria-label="Flowchart: Client to Server \(TLS\)">}

      assert String.ends_with?(html, "</svg></figure>")
    end

    test "classes only: no style, no colour, no font, no script, no link" do
      for source <- [
            "flowchart LR\n  A --> B{C} -.-> D[(E)]\n  subgraph S\n  D\n  end",
            "sequenceDiagram\n  A->>B: hi\n  Note over A,B: n\n  loop l\n  B-->>A: yo\n  end"
          ] do
        html = svg(source)
        refute html =~ "style"
        refute html =~ ~r/fill=|stroke=|font-|#[0-9a-f]{3,6}\b/
        refute html =~ ~r/<script|<a |href|<foreignObject|<image/
        refute html =~ ~r/\son\w+=/
      end
    end

    test "every class it writes has a rule in site.css" do
      html =
        svg(
          "flowchart TD\n  A --> B\n  A -.-> C\n  A ==> D\n  subgraph S\n  B\n  end\n  D -->|x| A"
        ) <>
          svg(
            "sequenceDiagram\n  A->>B: hi\n  Note over A: n\n  alt a\n  B-->>A: yo\n  else b\n  A-)B: z\n  end"
          )

      classes =
        ~r/class="([^"]+)"/
        |> Regex.scan(html)
        |> Enum.flat_map(fn [_, names] -> String.split(names) end)
        |> Enum.uniq()

      assert "d-node" in classes

      for class <- classes do
        assert @css =~ ~r/\.#{Regex.escape(class)}[\s,{]/, class
      end
    end

    test "the same source gives the same bytes" do
      source = "graph LR\n  A --> B --> C\n  C --> A"
      assert Diagram.render(source) == Diagram.render(source)
    end

    test "labels are escaped" do
      html = svg(~s(graph TD\n  A["<script>x</script> & 'q'"] -->|"<b>"| B))

      refute html =~ "<script"
      refute html =~ "<b>"
      assert html =~ "&lt;script&gt;x&lt;/script&gt; &amp; &#39;q&#39;"
      assert html =~ "&lt;b&gt;"
    end
  end

  describe "flowcharts" do
    test "graph and flowchart, top-down by default, or left to right" do
      for head <- ["graph", "graph TD", "graph TB", "flowchart TD", "flowchart LR"] do
        assert {:ok, _} = Diagram.render("#{head}\n  A --> B"), head
      end

      {w, h} = size(svg("graph TD\n  A --> B --> C"))
      assert h > w

      {w, h} = size(svg("graph LR\n  A --> B --> C"))
      assert w > h
    end

    test "the shapes: box, rounded, stadium, diamond, cylinder" do
      html = svg("graph TD\n  A[a] --> B(b) --> C([c]) --> D{d} --> E[(e)] --> F((f))")

      # a box, a rounded box and two stadiums are rects; a diamond and a cylinder are paths
      assert count(html, ~r/<rect class="d-node"/) == 4
      assert count(html, ~r/<path class="d-node"/) == 2
      for label <- ~w(a b c d e f), do: assert(html =~ ">#{label}</tspan>")
    end

    test "a node keeps its label however often it is named, and a bare id is its own label" do
      html = svg("graph TD\n  A[First] --> B\n  B --> A\n  A --> C")

      assert count(html, ~r/>First<\/tspan>/) == 1
      assert html =~ ">B</tspan>"
      assert count(html, ~r/class="d-node"/) == 3
    end

    test "arrows, plain lines, dotted and thick, with a label either way" do
      html =
        svg(
          "graph TD\n  A --> B\n  A --- C\n  A -.-> D\n  A ==> E\n  A -->|piped| F\n  A -- worded --> G"
        )
        |> wide()

      assert count(html, ~r/class="d-edge d-dashed"/) == 1
      assert count(html, ~r/class="d-edge d-thick"/) == 1
      # every edge but the plain line has a head
      assert count(html, ~r/class="d-head"/) == 5
      assert html =~ ">piped</tspan>"
      assert html =~ ">worded</tspan>"
      # a forward edge's label sits beside its last leg, with nothing behind it
      assert count(html, ~r/class="d-mask"/) == 0
      assert count(html, ~r/class="d-edge-label" text-anchor="start"/) == 2
    end

    test "a forward edge turns square, on the pixel grid, and stops inside its head" do
      html = svg("graph TD\n  A --> B\n  A --> C")

      # no curves: straight legs and rounded turns
      refute html =~ ~r/class="d-edge" d="[^"]* C/
      # edges out of one node turn on the same line
      [first, second] =
        Regex.scan(~r/class="d-edge" d="M[\d.]+ [\d.]+ L[\d.]+ ([\d.]+)/, html,
          capture: :all_but_first
        )

      assert first == second
      # nodes sit on half pixels, so 1px outlines are crisp
      assert html =~ ~r/<rect class="d-node" x="\d+\.5" y="\d+\.5"/
    end

    test "a subgraph is a dashed box round its nodes, with its title" do
      html = svg("graph TD\n  U --> W\n  subgraph Trust boundary\n    W --> D\n  end")

      assert count(html, ~r/class="d-group"/) == 1
      assert html =~ ~r{<text class="d-group-label"[^>]*>Trust boundary</text>}

      assert svg(
               "graph TD\n  subgraph one [The first]\n  A\n  end\n  subgraph two\n  B\n  end\n  A --> B"
             )
             |> count(~r/class="d-group"/) == 2
    end

    test "an edge that goes back up is drawn square, and nothing loops forever" do
      html = svg("graph TD\n  A --> B --> C\n  C --> A")
      assert html =~ ~r/<path class="d-edge" d="M[^"]* V[^"]* Q[^"]* H[^"]*"/
      assert {:ok, _} = Diagram.render("graph LR\n  A --> B\n  B --> A\n  A --> A")
    end

    test "comments, semicolons, a <br> and styling lines are taken in stride" do
      html =
        svg(
          "graph TD\n  %% a comment\n  A[one<br>two] --> B; B --> C\n  classDef x fill:#f00\n  style A fill:#f00"
        )

      assert html =~ ">one</tspan>"
      assert html =~ ">two</tspan>"
      refute html =~ "f00"
      refute html =~ "comment"
    end
  end

  describe "sequence diagrams" do
    test "participants in order of appearance, named with `as`" do
      html = svg("sequenceDiagram\n  participant B as Browser\n  B->>A: GET /\n  A-->>B: 200")

      assert count(html, ~r/<rect class="d-node"/) == 2
      assert count(html, ~r/class="d-life"/) == 2
      assert html =~ ">Browser</tspan>"
      assert html =~ ~s(aria-label="Sequence diagram: Browser to A: GET /; A to Browser: 200")
    end

    test "solid and dashed messages, filled and open heads, and a message to oneself" do
      html =
        svg(
          "sequenceDiagram\n  A->>B: one\n  B-->>A: two\n  A-)B: three\n  A->B: four\n  A->>A: think"
        )

      assert count(html, ~r/class="d-edge d-dashed"/) == 1
      assert count(html, ~r/class="d-head"/) == 3
      for word <- ~w(one two three four think), do: assert(html =~ ">#{word}</tspan>")
    end

    test "notes and frames" do
      html =
        svg(
          "sequenceDiagram\n  A->>B: x\n  Note over A,B: both\n  Note right of B: aside\n  alt ok\n    B-->>A: y\n  else not ok\n    B-->>A: z\n  end\n  loop retry\n    A->>B: again\n  end"
        )

      assert count(html, ~r/class="d-note"/) == 2
      assert count(html, ~r/class="d-frame"/) == 2
      assert html =~ ">alt ok</text>"
      assert html =~ ">not ok</text>"
      assert html =~ ">loop retry</text>"
    end
  end

  describe "on a phone" do
    @phone 304
    @review """
    flowchart TD
      P[New push on a pull request] --> Q{Same as an earlier push?}
      Q -->|yes| R[Reuse the earlier review]
      Q -->|no| S[Scanners<br>Semgrep, betterleaks, osv-scanner, zizmor]
      S --> V[Verifier]
      V -->|P1| C[Comments on the pull request]
      V -.->|every finding| D[(Findings data)]
      D -->|again| S
    """

    # each node's box in the narrow drawing, in page order: {x, y, w, h}
    defp rects(html) do
      for [_ | box] <-
            Regex.scan(
              ~r/<rect class="d-node" x="([\d.]+)" y="([\d.]+)" width="([\d.]+)" height="([\d.]+)"/,
              html
            ),
          do: box |> Enum.map(&elem(Float.parse(&1), 0)) |> List.to_tuple()
    end

    test "a wide flowchart has a second drawing that fits, a small one does not" do
      html = svg(@review)
      assert count(html, ~r/<svg /) == 2
      assert html =~ ~s(<svg class="d-wide")

      [_, w] = Regex.run(~r/width="([\d.]+)"/, narrow(html))
      assert elem(Float.parse(w), 0) <= @phone

      assert count(svg("graph TD\n  A --> B"), ~r/<svg /) == 1

      assert count(
               svg(
                 "sequenceDiagram\n  A->>B: a message far wider than any phone is, by a lot, truly"
               ),
               ~r/<svg /
             ) == 1
    end

    test "both drawings say the same thing, and lose no node, edge or label" do
      html = svg(@review)
      assert [[same], [same]] = Regex.scan(~r/aria-label="[^"]*"/, html)

      for drawing <- [wide(html), narrow(html)] do
        assert count(drawing, ~r/class="d-node"/) == 7
        assert count(drawing, ~r/class="d-head"/) == 7

        for label <- ["yes", "no", "P1", "every finding", "again"],
            do: assert(drawing =~ ">#{label}</tspan>")
      end
    end

    test "one node to a row, none over another" do
      for source <- [
            @review,
            "graph LR\n  A[One node] --> B[Another node] --> C[A third node]\n  A --> C\n  C --> A"
          ] do
        boxes = source |> svg() |> narrow() |> rects()
        assert length(boxes) >= 3

        for [{_, y, _, h}, {_, next, _, _}] <- Enum.chunk_every(boxes, 2, 1, :discard) do
          assert next >= y + h + 24
        end
      end
    end

    test "a branch is followed to its end, and a subgraph's nodes stay together" do
      names = fn source ->
        for [_, name] <-
              Regex.scan(~r/<tspan x="[^"]*" y="[^"]*">(Node \w)</, narrow(svg(source))),
            do: name
      end

      assert names.(
               "graph LR\n  A[Node a] --> B[Node b] --> C[Node c]\n  A --> D[Node d] --> E[Node e]"
             ) ==
               ["Node a", "Node b", "Node c", "Node d", "Node e"]

      assert names.(
               "graph LR\n  subgraph S\n  B[Node b]\n  D[Node d]\n  end\n  A[Node a] --> B --> C[Node c]\n  A --> D"
             ) == ["Node a", "Node b", "Node d", "Node c"]
    end

    test "a long name is broken, and only the details under it are grey" do
      html =
        narrow(
          svg(
            "graph LR\n  A[A name so long that it has to be broken on a phone<br>detail] --> B[Another]"
          )
        )

      assert count(html, ~r/<tspan x=/) >= 3
      assert count(html, ~r/<tspan class="d-sub"[^>]*>detail</) == 1
      assert count(html, ~r/class="d-sub"/) == 1
    end

    test "the stylesheet shows one drawing at a time" do
      assert @css =~ ~r/\n\.diagram \.d-narrow \{\s*display: none;/
      assert @css =~ ~r/\n  \.diagram \.d-wide \{\s*display: none;/
      assert @css =~ ~r/\n  \.diagram \.d-narrow \{\s*display: block;/
    end
  end

  describe "what it refuses" do
    test "other diagram types, and nothing at all" do
      for source <- [
            "",
            "pie title x\n  \"a\": 1",
            "gantt\n  title x",
            "classDiagram\n  A <|-- B",
            "graph RL\n  A --> B",
            "hello"
          ] do
        assert Diagram.render(source) == :error, source
      end
    end

    test "a line that does not parse, an open block, a nested subgraph" do
      for source <- [
            "graph TD\n  A -->",
            "graph TD\n  A ~~~ B",
            "graph TD",
            "graph TD\n  subgraph S\n  A --> B",
            "graph TD\n  subgraph S\n  subgraph T\n  A\n  end\n  end",
            "graph TD\n  A --> B\n  end",
            "sequenceDiagram",
            "sequenceDiagram\n  A->>B: x\n  end",
            "sequenceDiagram\n  loop x\n  A->>B: x",
            "sequenceDiagram\n  Note sideways: x",
            "sequenceDiagram\n  just words"
          ] do
        assert Diagram.render(source) == :error, source
      end
    end
  end
end
