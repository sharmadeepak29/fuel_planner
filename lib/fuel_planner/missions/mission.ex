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
      with: step_changeset_fun(attrs),
      required: true,
      required_message: "add at least one Step",
      sort_param: :steps_sort,
      drop_param: :steps_drop
    )
  end

  # "Add step" submits `steps_sort: [..., "new"]`, which makes Ecto append an
  # empty Step. Pre-fill that Step with the one that continues the Flight Path.
  defp step_changeset_fun(%{"steps_sort" => [_ | _] = sort} = attrs) do
    if List.last(sort) == "new" do
      added_position = length(sort) - 1
      {maneuver, planet} = attrs |> previous_step(sort) |> FlightPath.next_step()

      fn
        step, params, ^added_position ->
          Step.changeset(%{step | maneuver: maneuver, planet: planet}, params)

        step, params, _position ->
          Step.changeset(step, params)
      end
    else
      &Step.changeset/2
    end
  end

  defp step_changeset_fun(_attrs), do: &Step.changeset/2

  defp previous_step(attrs, sort) do
    with key when is_binary(key) <- Enum.at(sort, -2),
         %{} = params <- get_in(attrs, ["steps", key]) do
      step = %Step{} |> Step.changeset(params) |> apply_changes()
      {step.maneuver, step.planet}
    else
      _no_previous_step -> nil
    end
  end

  @doc "The mission's Flight Path as `{maneuver, planet}` Steps."
  @spec flight_path(t()) :: FlightPath.t()
  def flight_path(%__MODULE__{steps: steps}) do
    Enum.map(steps, &{&1.maneuver, &1.planet})
  end
end
