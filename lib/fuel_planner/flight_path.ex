defmodule FuelPlanner.FlightPath do
  @moduledoc """
  A Flight Path is the ordered sequence of Steps a spacecraft performs.

  A Flight Path is *continuous* when its launches and landings alternate and
  every launch is made from the Planet of the landing just before it. A
  discontinuous Flight Path can still have its fuel calculated, but cannot
  physically be flown.
  """

  alias FuelPlanner.Planet

  @type maneuver :: :launch | :land
  @type step :: {maneuver(), Planet.t()}
  @type t :: [step()]

  @type discontinuity :: :repeated_maneuver | {:launched_elsewhere, Planet.t(), Planet.t()}
  @type continuity :: :continuous | {:discontinuous, pos_integer(), discontinuity()}

  @doc "The supported Maneuvers, in display order."
  @spec maneuvers() :: [maneuver()]
  def maneuvers, do: [:launch, :land]

  @doc "Human-readable name of a Maneuver."
  @spec maneuver_name(maneuver()) :: String.t()
  def maneuver_name(:launch), do: "Launch"
  def maneuver_name(:land), do: "Land"

  @doc """
  Checks whether a Flight Path is continuous.

  Returns `:continuous`, or `{:discontinuous, step_number, reason}` for the
  first offending Step (numbered from 1).
  """
  @spec continuity(t()) :: continuity()
  def continuity(flight_path) do
    flight_path
    |> Enum.with_index(1)
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(:continuous, fn [{previous, _}, {step, step_number}] ->
      if reason = discontinuity(previous, step), do: {:discontinuous, step_number, reason}
    end)
  end

  @doc """
  Suggests the next Step that keeps a Flight Path continuous, given the last
  Step so far (or `nil`). Parts that cannot be inferred are `nil`: after a
  launch the spacecraft could land anywhere.
  """
  @spec next_step({maneuver() | nil, Planet.t() | nil} | nil) ::
          {maneuver() | nil, Planet.t() | nil}
  def next_step({:land, planet}), do: {:launch, planet}
  def next_step({:launch, _planet}), do: {:land, nil}
  def next_step(_no_previous_maneuver), do: {nil, nil}

  defp discontinuity({maneuver, _}, {maneuver, _}), do: :repeated_maneuver

  defp discontinuity({:land, landed_on}, {:launch, launched_from})
       when landed_on != launched_from,
       do: {:launched_elsewhere, landed_on, launched_from}

  defp discontinuity(_previous, _step), do: nil
end
