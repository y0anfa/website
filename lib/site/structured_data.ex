defmodule Site.StructuredData do
  @moduledoc """
  The JSON-LD of an essay or a note: a schema.org `BlogPosting`, so a search
  engine knows the title, the date and the author without guessing.

  It sits in a `<script type="application/ld+json">`. That is data, not a script:
  the browser never runs it, so the CSP does not need its hash.
  """

  alias Site.Entry

  @doc "The JSON text of an entry, safe inside a script tag. A project has none."
  @spec render(Entry.t()) :: String.t() | nil
  def render(%Entry{type: :project}), do: nil

  def render(%Entry{} = entry) do
    url = Site.Config.absolute(Entry.path(entry))
    %{title: job, company: company, url: company_url} = Site.Config.role()

    # String keys, never atoms: a small map with string keys is always encoded in
    # the same order, which keeps the build deterministic.
    %{
      "@context" => "https://schema.org",
      "@type" => "BlogPosting",
      "headline" => entry.title,
      "description" => entry.description,
      "datePublished" => Date.to_iso8601(entry.date),
      "inLanguage" => "en",
      "url" => url,
      "mainEntityOfPage" => url,
      "image" => Site.OG.url(entry.slug),
      "author" => %{
        "@type" => "Person",
        "name" => Site.Config.name(),
        "url" => Site.Config.absolute("/"),
        "jobTitle" => job,
        "worksFor" => %{"@type" => "Organization", "name" => company, "url" => company_url},
        "sameAs" => [Site.Config.linkedin(), Site.Config.github()]
      }
    }
    |> JSON.encode!()
    |> String.replace("<", "\\u003c")
  end
end
