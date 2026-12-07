defmodule FuelPlannerWeb.MissionComponents do
  @moduledoc """
  Function components for planning a mission: Flight Path Steps, the fuel
  summary and the continuity warning.
  """

  use FuelPlannerWeb, :html

  alias FuelPlanner.{FlightPath, Planet}

  @doc """
  Renders one Step of the Flight Path, with its Fuel Requirement and a remove
  button. Must be rendered inside `<.inputs_for>` of a form whose embed uses
  `steps_sort` / `steps_drop` params.
  """
  attr :step, Phoenix.HTML.Form, required: true, doc: "the Step's nested form"
  attr :form_name, :string, required: true, doc: "the parent form's name, e.g. \"mission\""
  attr :fuel_requirement, :integer, default: nil, doc: "the Step's Fuel Requirement, if known"

  def step_row(assigns) do
    ~H"""
    <div id={"step-#{@step.index}"} class="flex items-start gap-3">
      <input type="hidden" name={"#{@form_name}[steps_sort][]"} value={@step.index} />
      <span class="badge badge-neutral mt-2.5 w-8 shrink-0">{@step.index + 1}</span>
      <div class="grid flex-1 grid-cols-2 gap-3">
        <.input
          field={@step[:maneuver]}
          type="select"
          prompt="Choose maneuver"
          options={maneuver_options()}
          aria-label={"Step #{@step.index + 1} maneuver"}
        />
        <.input
          field={@step[:planet]}
          type="select"
          prompt="Choose planet"
          options={planet_options()}
          aria-label={"Step #{@step.index + 1} planet"}
        />
      </div>
      <span
        id={"fuel-requirement-#{@step.index}"}
        class="mt-2.5 w-28 shrink-0 text-right font-mono text-sm tabular-nums text-base-content/70"
      >
        {format_optional_kg(@fuel_requirement)}
      </span>
      <button
        id={"remove-step-#{@step.index}"}
        type="button"
        name={"#{@form_name}[steps_drop][]"}
        value={@step.index}
        phx-click={JS.dispatch("change")}
        class="btn btn-ghost btn-square btn-sm mt-1.5"
        aria-label={"Remove step #{@step.index + 1}"}
      >
        <.icon name="hero-trash" class="size-4" />
      </button>
    </div>
    """
  end

  @doc "Renders the Total Fuel, or a hint while the mission is incomplete."
  attr :summary, :map, required: true, doc: "the mission summary, or `nil` while invalid"

  def fuel_summary(assigns) do
    ~H"""
    <div class="stats w-full bg-base-200 shadow-sm">
      <div class="stat">
        <div class="stat-title">Total Fuel</div>
        <div id="total-fuel" class="stat-value font-mono tabular-nums">
          {format_optional_kg(@summary && @summary.total_fuel)}
        </div>
        <div :if={is_nil(@summary)} class="stat-desc">
          Enter a positive Equipment Mass and add at least one complete Step.
        </div>
        <div :if={@summary && 0 in @summary.fuel_requirements} id="zero-fuel-note" class="stat-desc">
          Steps showing 0 kg need no fuel at this mass: each Maneuver only needs fuel once the spacecraft is heavy enough.
        </div>
      </div>
    </div>
    """
  end

  @doc "Warns, without blocking the calculation, when the Flight Path is discontinuous."
  attr :summary, :map, required: true, doc: "the mission summary, or `nil` while invalid"

  def continuity_warning(assigns) do
    ~H"""
    <div
      :if={@summary && @summary.continuity != :continuous}
      id="continuity-warning"
      role="alert"
      class="alert alert-warning"
    >
      <.icon name="hero-exclamation-triangle" class="size-5" />
      <span>{continuity_message(@summary.continuity)}</span>
    </div>
    """
  end

  @doc "Formats a mass in kilograms with thousands separators, e.g. `51,898 kg`."
  @spec format_kg(non_neg_integer()) :: String.t()
  def format_kg(kg) do
    digits =
      kg
      |> Integer.to_string()
      |> String.reverse()
      |> String.replace(~r/(\d{3})(?=\d)/, "\\1,")
      |> String.reverse()

    digits <> " kg"
  end

  defp format_optional_kg(nil), do: "—"
  defp format_optional_kg(kg), do: format_kg(kg)

  defp continuity_message({:discontinuous, step_number, :repeated_maneuver}) do
    "Step #{step_number} repeats the previous maneuver: launches and landings should alternate."
  end

  defp continuity_message({:discontinuous, step_number, {:launched_elsewhere, landed, launched}}) do
    "Step #{step_number} launches from #{Planet.name(launched)}, " <>
      "but the spacecraft last landed on #{Planet.name(landed)}."
  end

  defp maneuver_options do
    Enum.map(FlightPath.maneuvers(), &{FlightPath.maneuver_name(&1), &1})
  end

  defp planet_options, do: Enum.map(Planet.all(), &{Planet.name(&1), &1})
end
