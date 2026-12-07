defmodule FuelPlanner.Missions.Step do
  @moduledoc """
  One Step of a mission's Flight Path: a Maneuver performed at a Planet.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias FuelPlanner.{FlightPath, Planet}

  @type t :: %__MODULE__{maneuver: FlightPath.maneuver() | nil, planet: Planet.t() | nil}

  @primary_key false
  embedded_schema do
    field(:maneuver, Ecto.Enum, values: FlightPath.maneuvers())
    field(:planet, Ecto.Enum, values: Planet.all())
  end

  @doc false
  def changeset(step, attrs) do
    step
    |> cast(attrs, [:maneuver, :planet])
    |> validate_required([:maneuver, :planet])
  end
end
