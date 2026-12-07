defmodule FuelPlanner.Planet do
  @moduledoc """
  The Planets a spacecraft can launch from or land on, with their surface gravity (m/s²).
  """

  @type t :: :earth | :moon | :mars

  @gravity [earth: 9.807, moon: 1.62, mars: 3.711]

  @doc "All supported Planets, in display order."
  @spec all() :: [t()]
  def all, do: Keyword.keys(@gravity)

  @doc "Surface gravity of a Planet."
  @spec gravity(t()) :: float()
  def gravity(planet), do: Keyword.fetch!(@gravity, planet)

  @doc "Human-readable name of a Planet."
  @spec name(t()) :: String.t()
  def name(planet), do: planet |> Atom.to_string() |> String.capitalize()
end
