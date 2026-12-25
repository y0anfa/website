defmodule Site.ReadOnTest do
  @moduledoc """
  What leads a reader on: the reading time, the author line, the next entry, the
  feed, the sitemap and the structured data.
  """

  use ExUnit.Case, async: true

  import Site.TestHelpers

  alias Site.{Entry, Feed, StructuredData, View}

  @css File.read!("assets/css/site.css")
  @entries ~w(escape-me first-essay second-essay small-note widget)

  setup_all do
    # OTP's XML parser, which the site itself does not need
    Mix.ensure_application!(:xmerl)
    %{tree: build_fixtures() |> read_tree()}
  end

  defp entry(type, slug, attrs \\ []) do
    struct!(
      Entry,
      Map.merge(
        %{type: type, slug: slug, title: slug, date: ~D[2026-10-28], description: "d", html: ""},
        Map.new(attrs)
      )
    )
  end

  # The text of every element with this name. A parse error exits, so this also
  # checks that the file is well-formed.
  defp texts(xml, name) do
    {doc, _rest} = xml |> :binary.bin_to_list() |> :xmerl_scan.string(quiet: true)

    for node <- :xmerl_xpath.string(~c"//#{name}", doc) do
      ~c"string(.)" |> :xmerl_xpath.string(node) |> elem(2) |> List.to_string()
    end
  end

  describe "the reading time" do
    test "counts words, not code, diagrams or punctuation" do
      words = String.duplicate("word ", 460)
      code = "```elixir\n" <> String.duplicate("code ", 2000) <> "\n```\n"

      assert View.reading_minutes(words) == 2
      assert View.reading_minutes(words <> "\n\n" <> code <> "\n" <> words) == 4
      assert View.reading_minutes(String.duplicate("-- ", 2000)) == 1
      assert View.reading_minutes("") == 1
    end

    test "is on essays and notes, not on a project", %{tree: tree} do
      assert tree["first-essay/index.html"] =~ "1 min read"
      assert tree["small-note/index.html"] =~ "1 min read"
      refute tree["widget/index.html"] =~ "min read"
    end
  end

  describe "the next read" do
    test "is the next older essay or note, and wraps from the oldest to the newest" do
      entries =
        [a, p, b, c] = [
          entry(:essay, "a"),
          entry(:project, "p"),
          entry(:note, "b"),
          entry(:essay, "c")
        ]

      assert View.next_read(a, entries).href == "/b/"
      assert View.next_read(p, entries).href == "/b/"
      assert View.next_read(b, entries).href == "/c/"
      assert View.next_read(c, entries).href == "/a/"
    end

    test "is nothing when there is no other essay or note" do
      a = entry(:essay, "a")
      assert View.next_read(a, [a]) == nil
      assert View.next_read(a, [a, entry(:project, "p")]) == nil
    end

    test "every entry page has one, to another page that exists", %{tree: tree} do
      for slug <- @entries do
        assert [[_, href]] =
                 Regex.scan(~r/<a class="next" href="([^"]+)"/, tree["#{slug}/index.html"])

        assert Map.has_key?(tree, String.trim_leading(href, "/") <> "index.html"), slug
        refute href in ["/#{slug}/", "/widget/"], slug
      end
    end

    test "has the title and the summary, and stands before the end", %{tree: tree} do
      html = tree["first-essay/index.html"]

      assert html =~
               ~r{<a class="next" href="/second-essay/">\s*<span class="next-label">Read next</span>\s*<span class="next-title">Second essay</span>\s*<span class="next-summary">The short line on the timeline\.</span>\s*</a>\s*</aside>\s*<footer class="article-end">}
    end

    test "has the ring of a row on the home, level with its title, filled on hover and focus" do
      assert @css =~ ~r/\n\.next::before \{[^}]*left: -30px;[^}]*width: 7px;/

      assert @css =~
               ~r/\n\.next:is\(:hover, :focus-visible\)::before \{[^}]*background: var\(--text\);/
    end
  end

  test "the author line is on every entry and nowhere else, with no email", %{tree: tree} do
    for slug <- @entries do
      html = tree["#{slug}/index.html"]

      assert html =~
               ~s(<p class="author">Written by Yoan Faure, security engineer at <a class="text-link" href="https://riot.ai" rel="noopener">Riot</a>. Find me on <a class="text-link" href="https://www.linkedin.com/in/yoan-faure" rel="me noopener">LinkedIn</a>.</p>),
             slug

      refute html =~ "@yoanfaure.com", slug
    end

    for page <- ["index.html", "404.html"], do: refute(tree[page] =~ "read-on", page)
  end

  describe "the feed" do
    test "is well-formed and has every entry in timeline order", %{tree: tree} do
      feed = tree["feed.xml"]

      assert texts(feed, "item/link") == [
               "https://yoanfaure.com/second-essay/",
               "https://yoanfaure.com/widget/",
               "https://yoanfaure.com/small-note/",
               "https://yoanfaure.com/escape-me/",
               "https://yoanfaure.com/first-essay/"
             ]

      assert texts(feed, "item/guid") == texts(feed, "item/link")
      assert "Wed, 28 Oct 2026 00:00:00 +0000" in texts(feed, "item/pubDate")
      assert ~S|Tom & "Jerry" <script>alert(1)</script>| in texts(feed, "item/title")
      refute feed =~ "unfinished"
    end

    test "carries the full text", %{tree: tree} do
      assert Enum.any?(texts(tree["feed.xml"], "content:encoded"), &(&1 =~ "<li>one</li>"))
    end

    test "every link in a body is absolute, and a diagram is a link to the page" do
      url = "https://yoanfaure.com/x/"

      html =
        ~s(<a href="/rhino/">r</a><a href="#fn-1">1</a><a href="https://a.b/">a</a>) <>
          ~s(<figure class="diagram"><svg>\n</svg></figure><p>after</p>)

      assert Feed.body(html, url) ==
               ~s(<a href="https://yoanfaure.com/rhino/">r</a><a href="#{url}#fn-1">1</a><a href="https://a.b/">a</a>) <>
                 ~s(<p><a href="#{url}">See the diagram on the page</a></p><p>after</p>)
    end

    test "every page points at it", %{tree: tree} do
      for {path, html} <- tree, String.ends_with?(path, ".html") do
        assert html =~
                 ~s(<link rel="alternate" type="application/rss+xml" title="Yoan Faure" href="/feed.xml">),
               path
      end
    end
  end

  test "the sitemap is well-formed: the home, then every entry, no 404 and no date", %{tree: tree} do
    assert texts(tree["sitemap.xml"], "loc") ==
             ["https://yoanfaure.com/" | texts(tree["feed.xml"], "item/link")]

    refute tree["sitemap.xml"] =~ "lastmod"
  end

  describe "the metadata" do
    defp data(html) do
      case Regex.run(~r{<script type="application/ld\+json">(.*?)</script>}s, html) do
        [_, json] -> JSON.decode!(json)
        nil -> nil
      end
    end

    test "an essay and a note say when they were published and by whom", %{tree: tree} do
      html = tree["second-essay/index.html"]
      assert html =~ ~r/<meta property="article:published_time" content="2026-\d\d-\d\d">/
      assert html =~ ~s(<meta name="author" content="Yoan Faure">)

      assert %{
               "@type" => "BlogPosting",
               "headline" => "Second essay",
               "url" => "https://yoanfaure.com/second-essay/",
               "image" => "https://yoanfaure.com/og/second-essay.png",
               "author" => %{"@type" => "Person", "name" => "Yoan Faure"}
             } = data(html)

      assert data(tree["small-note/index.html"])["datePublished"] == "2026-10-28"
    end

    test "a project, the home and the 404 have none", %{tree: tree} do
      for page <- ["widget/index.html", "index.html", "404.html"] do
        refute tree[page] =~ "article:published_time", page
        assert data(tree[page]) == nil, page
      end
    end

    test "a title cannot close the script it is in", %{tree: tree} do
      json = StructuredData.render(entry(:essay, "x", title: "</script><script>alert(1)"))
      refute json =~ "<"
      assert JSON.decode!(json)["headline"] == "</script><script>alert(1)"
      assert data(tree["escape-me/index.html"])["headline"] =~ "<script>alert(1)</script>"
    end
  end
end
