defmodule Site.FontsTest do
  @moduledoc """
  The published fonts are subsets (README, Fonts). A character they lack falls back
  to a system font, so the words of the site must stay inside their ranges.
  """

  use ExUnit.Case, async: true

  @readme File.read!("README.md")

  # The ranges of the README's command: the ones the files were built with.
  defp ranges do
    [_, list] = Regex.run(~r/^U="([^"]+)"$/m, @readme)

    for range <- String.split(list, ",") do
      case range |> String.replace_prefix("U+", "") |> String.split("-") do
        [one] -> String.to_integer(one, 16)..String.to_integer(one, 16)
        [first, last] -> String.to_integer(first, 16)..String.to_integer(last, 16)
      end
    end
  end

  test "every character of the content and the templates is in the subset" do
    ranges = [0x2500..0x257F | ranges()]

    for path <- Path.wildcard("{content,templates}/**/*.{md,eex}") do
      missing =
        for <<c::utf8 <- File.read!(path)>>,
            c not in [?\n, ?\t],
            not Enum.any?(ranges, &(c in &1)),
            uniq: true,
            do: <<c::utf8>>

      assert missing == [], "#{path} uses characters the fonts lack: #{inspect(missing)}"
    end
  end

  test "the text font stays light" do
    assert File.stat!("assets/fonts/InterVariable.woff2").size < 80_000
    assert File.stat!("assets/fonts/InterVariable-Italic.woff2").size < 80_000
    assert File.stat!("assets/fonts/JetBrainsMono-Regular.woff2").size < 60_000
  end
end
