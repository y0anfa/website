defmodule Site.Sitemap do
  @moduledoc """
  `/sitemap.xml`: the address of the home and of every entry page.

  It has no `lastmod`. The content keeps the day an entry was published, not the
  day it was last changed, and a date that is wrong is worse than none.
  """

  alias Site.{Content, Entry, Log}

  @path "/sitemap.xml"

  @doc "The URL path of the sitemap."
  @spec path() :: String.t()
  def path, do: @path

  @doc "Renders the sitemap for the loaded content: the home, then the entries in timeline order."
  @spec render(Content.t()) :: String.t()
  def render(%Content{} = content) do
    entries = content |> Content.entries() |> Log.sort() |> Enum.map(&Entry.path/1)

    urls =
      Enum.map_join(["/" | entries], fn path ->
        "<url><loc>#{Site.HTML.escape(Site.Config.absolute(path))}</loc></url>\n"
      end)

    """
    <?xml version="1.0" encoding="UTF-8"?>
    <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
    #{urls}</urlset>
    """
  end

  @doc "`robots.txt`: everything is allowed, and the sitemap is here."
  @spec robots() :: String.t()
  def robots, do: "User-agent: *\nAllow: /\n\nSitemap: #{Site.Config.absolute(@path)}\n"
end
