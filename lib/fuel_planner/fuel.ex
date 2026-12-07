defmodule FuelPlanner.Fuel do
  @moduledoc """
  Calculates the fuel needed to fly a Flight Path.

  Fuel has mass too, so every Maneuver also needs Additional Fuel to carry its
  own fuel, repeated until the Additional Fuel is zero or less. Across a Flight
  Path, each Step must also carry the fuel for every Step after it, so the
  calculation runs from the last Step back to the first.
  """

  alias FuelPlanner.{FlightPath, Planet}

  @type result :: %{total_fuel: non_neg_integer(), fuel_requirements: [non_neg_integer()]}

  @doc """
  Fuel Requirement for a single Maneuver at a Planet, when moving `mass` kg
  (the Equipment Mass plus any fuel carried for later Steps).
  """
  @spec fuel_requirement(FlightPath.maneuver(), Planet.t(), number()) :: non_neg_integer()
  def fuel_requirement(maneuver, planet, mass) do
    add_additional_fuel(maneuver, Planet.gravity(planet), mass, 0)
  end

  @doc """
  Total Fuel and per-Step Fuel Requirements (in Flight Path order) for a
  spacecraft with the given Equipment Mass.
  """
  @spec calculate(pos_integer(), FlightPath.t()) :: result()
  def calculate(equipment_mass, flight_path) do
    {reversed_requirements, total_fuel} =
      flight_path
      |> Enum.reverse()
      |> Enum.map_reduce(0, fn {maneuver, planet}, fuel_for_later_steps ->
        fuel = fuel_requirement(maneuver, planet, equipment_mass + fuel_for_later_steps)
        {fuel, fuel_for_later_steps + fuel}
      end)

    %{total_fuel: total_fuel, fuel_requirements: Enum.reverse(reversed_requirements)}
  end

  # Adds the fuel for `mass`, then the Additional Fuel to carry that fuel, and
  # so on until the Additional Fuel is zero or less.
  defp add_additional_fuel(maneuver, gravity, mass, total) do
    case base_fuel(maneuver, gravity, mass) do
      fuel when fuel > 0 -> add_additional_fuel(maneuver, gravity, fuel, total + fuel)
      _no_more_fuel -> total
    end
  end

  # Fuel to move `mass` through one Maneuver, ignoring the mass of the fuel itself.
  defp base_fuel(:launch, gravity, mass), do: floor(mass * gravity * 0.042 - 33)
  defp base_fuel(:land, gravity, mass), do: floor(mass * gravity * 0.033 - 42)
end
