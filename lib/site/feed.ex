defmodule Site.Feed do
  @moduledoc """
  `/feed.xml`: every entry in timeline order, as RSS 2.0 with the full text.

  A reader shows the text without `site.css` and away from the site, so the body
  changes in two ways: a link inside the site becomes absolute, and a diagram
  (an SVG that only the stylesheet colours) becomes a link to the page.

  There is no build date in the file: each item has the date of its entry, at
  midnight UTC, and the build stays deterministic.
  """

  alias Site.{Content, Entry, Log}

  import Site.HTML, only: [escape: 1]

  @path "/feed.xml"

  @doc "The URL path of the feed."
  @spec path() :: String.t()
  def path, do: @path

  @doc "Renders the feed for the loaded content."
  @spec render(Content.t()) :: String.t()
  def render(%Content{home: home} = content) do
    items = content |> Content.entries() |> Log.sort() |> Enum.map_join(&item/1)

    """
    <?xml version="1.0" encoding="UTF-8"?>
    <rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom" xmlns:content="http://purl.org/rss/1.0/modules/content/">
    <channel>
    <title>#{escape(Site.Config.name())}</title>
    <link>#{escape(Site.Config.absolute("/"))}</link>
    <description>#{escape(home.description)}</description>
    <language>en</language>
    <atom:link href="#{escape(Site.Config.absolute(@path))}" rel="self" type="application/rss+xml"/>
    #{items}</channel>
    </rss>
    """
  end

  defp item(%Entry{} = entry) do
    url = Site.Config.absolute(Entry.path(entry))

    """
    <item>
    <title>#{escape(entry.title)}</title>
    <link>#{escape(url)}</link>
    <guid isPermaLink="true">#{escape(url)}</guid>
    <pubDate>#{Calendar.strftime(entry.date, "%a, %d %b %Y")} 00:00:00 +0000</pubDate>
    <description>#{escape(entry.description)}</description>
    <content:encoded>#{escape(body(entry.html, url))}</content:encoded>
    </item>
    """
  end

  @doc "An entry's HTML as the feed carries it: absolute links, and a link for each diagram."
  @spec body(String.t(), String.t()) :: String.t()
  def body(html, url) do
    html
    |> String.replace(
      ~r{<figure class="diagram">.*?</figure>}s,
      ~s(<p><a href="#{escape(url)}">See the diagram on the page</a></p>)
    )
    |> String.replace(~s(href="#), ~s(href="#{escape(url)}#))
    |> String.replace(~r{(href|src)="/(?!/)}, ~s(\\1="#{escape(Site.Config.absolute("/"))}))
  end
end
