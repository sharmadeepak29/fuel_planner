defmodule FuelPlannerWeb.MissionLive do
  @moduledoc """
  Lets the user build a mission (Equipment Mass and Flight Path) and shows the
  fuel it needs, recalculated on every change.
  """

  use FuelPlannerWeb, :live_view

  import FuelPlannerWeb.MissionComponents

  alias FuelPlanner.Missions
  alias FuelPlanner.Missions.Mission

  @impl true
  def mount(_params, _session, socket) do
    changeset = Missions.change_mission(Missions.new_mission())
    {:ok, assign_mission(socket, changeset)}
  end

  @impl true
  def handle_event("validate", %{"mission" => params}, socket) do
    {:noreply, assign_mission(socket, Missions.change_mission(%Mission{}, params))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.header>
        Interplanetary Fuel Planner
        <:subtitle>
          Build a Flight Path and see the fuel needed to fly it.
        </:subtitle>
      </.header>

      <.form for={@form} id="mission-form" phx-change="validate" phx-submit="validate">
        <.input
          field={@form[:equipment_mass]}
          type="number"
          label="Equipment Mass (kg)"
          min="1"
          step="1"
          inputmode="numeric"
          placeholder="e.g. 28801"
        />

        <fieldset class="fieldset mt-4 gap-2">
          <legend class="fieldset-legend text-base">Flight Path</legend>
          <.inputs_for :let={step} field={@form[:steps]}>
            <.step_row
              step={step}
              form_name={@form.name}
              fuel_requirement={fuel_requirement(@summary, step.index)}
            />
          </.inputs_for>
          <p
            :for={error <- @form[:steps].errors}
            id="empty-flight-path"
            class="text-sm text-base-content/70"
          >
            No Steps yet: {translate_error(error)}.
          </p>
          <input type="hidden" name={"#{@form.name}[steps_drop][]"} />
          <.button
            id="add-step"
            type="button"
            name={"#{@form.name}[steps_sort][]"}
            value="new"
            phx-click={JS.dispatch("change")}
            class="btn btn-soft btn-primary mt-2 w-fit"
          >
            <.icon name="hero-plus" class="size-4" /> Add step
          </.button>
        </fieldset>
      </.form>

      <.continuity_warning summary={@summary} />
      <.fuel_summary summary={@summary} />
    </Layouts.app>
    """
  end

  defp assign_mission(socket, changeset) do
    socket
    |> assign(:form, to_form(changeset, action: :validate))
    |> assign(:summary, summary_or_nil(Missions.summarize(changeset)))
  end

  # Components only need the summary or nothing (while the mission is invalid).
  defp summary_or_nil({:ok, summary}), do: summary
  defp summary_or_nil(:error), do: nil

  defp fuel_requirement(nil, _index), do: nil
  defp fuel_requirement(summary, index), do: Enum.at(summary.fuel_requirements, index)
end
