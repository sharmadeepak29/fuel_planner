defmodule FuelPlanner.Missions.Mission do
  @moduledoc """
  A mission as entered by the user: the spacecraft's Equipment Mass and its
  Flight Path. Not persisted; used to validate user input.
  """

  use Ecto.Schema

  import Ecto.Changeset

  alias FuelPlanner.FlightPath
  alias FuelPlanner.Missions.Step

  @type t :: %__MODULE__{equipment_mass: pos_integer() | nil, steps: [Step.t()]}

  @primary_key false
  embedded_schema do
    field(:equipment_mass, :integer)
    embeds_many(:steps, Step, on_replace: :delete)
  end

  @doc false
  def changeset(mission, attrs) do
    mission
    |> cast(attrs, [:equipment_mass])
    |> validate_required([:equipment_mass])
    |> validate_number(:equipment_mass, greater_than: 0)
    |> cast_embed(:steps,
      with: &Step.changeset/2,
      sort_param: :steps_sort,
      drop_param: :steps_drop
    )
  end

  @doc "The mission's Flight Path as `{maneuver, planet}` Steps."
  @spec flight_path(t()) :: FlightPath.t()
  def flight_path(%__MODULE__{steps: steps}) do
    Enum.map(steps, &{&1.maneuver, &1.planet})
  end
end
