defmodule FuelPlanner.Missions do
  @moduledoc """
  Plans missions: validates a mission entered by the user and works out the
  fuel it needs.
  """

  alias FuelPlanner.{FlightPath, Fuel}
  alias FuelPlanner.Missions.{Mission, Step}

  @type summary :: %{
          total_fuel: non_neg_integer(),
          fuel_requirements: [non_neg_integer()],
          continuity: FlightPath.continuity()
        }

  @doc "A blank mission: no Equipment Mass yet, and one blank Step."
  @spec new_mission() :: Mission.t()
  def new_mission, do: %Mission{steps: [%Step{}]}

  @doc "Builds a changeset for a mission from user input."
  @spec change_mission(Mission.t(), map()) :: Ecto.Changeset.t()
  def change_mission(%Mission{} = mission, attrs \\ %{}) do
    Mission.changeset(mission, attrs)
  end

  @doc """
  Summarises a valid mission: Total Fuel, per-Step Fuel Requirements and
  whether its Flight Path is continuous. Returns `:error` while the mission is
  invalid, since a partial Flight Path would give misleading figures.
  """
  @spec summarize(Ecto.Changeset.t()) :: {:ok, summary()} | :error
  def summarize(changeset) do
    case Ecto.Changeset.apply_action(changeset, :summarize) do
      {:ok, mission} ->
        flight_path = Mission.flight_path(mission)

        summary =
          mission.equipment_mass
          |> Fuel.calculate(flight_path)
          |> Map.put(:continuity, FlightPath.continuity(flight_path))

        {:ok, summary}

      {:error, _changeset} ->
        :error
    end
  end
end
