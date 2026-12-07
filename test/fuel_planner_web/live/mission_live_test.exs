defmodule FuelPlannerWeb.MissionLiveTest do
  use FuelPlannerWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias FuelPlanner.Fuel

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]

  # Builds the params a browser sends for a mission form with the given Steps.
  defp mission_params(equipment_mass, steps) do
    indexed = Enum.with_index(steps)

    %{
      mission: %{
        equipment_mass: equipment_mass,
        steps_sort: Enum.map(indexed, fn {_step, index} -> to_string(index) end),
        steps:
          Map.new(indexed, fn {{maneuver, planet}, index} ->
            {to_string(index), %{maneuver: maneuver, planet: planet}}
          end)
      }
    }
  end

  defp change(view, params), do: view |> form("#mission-form") |> render_change(params)

  # The Add and Remove buttons trigger a client-side "change" (JS.dispatch) that
  # carries the button's name/value, which LiveViewTest cannot run. These
  # helpers check the button is wired with that name/value, then send the
  # params the browser would.
  defp click_add_step(view, step_count) do
    assert has_element?(view, ~s|#add-step[name="mission[steps_sort][]"][value="new"]|)

    existing = Enum.map(0..(step_count - 1)//1, &to_string/1)
    change(view, %{mission: %{steps_sort: existing ++ ["new"]}})
  end

  defp click_remove_step(view, index) do
    assert has_element?(
             view,
             ~s|#remove-step-#{index}[name="mission[steps_drop][]"][value="#{index}"]|
           )

    change(view, %{mission: %{steps_drop: [to_string(index)]}})
  end

  defp total_fuel(view), do: view |> element("#total-fuel") |> render()
  defp format(kg), do: FuelPlannerWeb.MissionComponents.format_kg(kg)

  test "starts with a blank Equipment Mass, one blank Step and no Total Fuel", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#step-0")
    refute has_element?(view, "#step-1")
    assert total_fuel(view) =~ "—"
  end

  test "Step selects show a placeholder prompt that cannot be re-selected once a choice is made",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(
             view,
             ~s|#mission_steps_0_maneuver option[value=""]:not([disabled])|,
             "Choose maneuver"
           )

    assert has_element?(view, ~s|#mission_steps_0_planet option[value=""]|, "Choose planet")

    change(view, mission_params("28801", launch: :earth))

    assert has_element?(view, ~s|#mission_steps_0_maneuver option[value=""][disabled]|)
    assert has_element?(view, ~s|#mission_steps_0_planet option[value=""][disabled]|)
  end

  test "shows the Total Fuel and per-Step Fuel Requirements for the Apollo 11 mission",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    change(view, mission_params("28801", @apollo_11))

    assert total_fuel(view) =~ "51,898 kg"
    assert view |> element("#fuel-requirement-3") |> render() =~ "13,447 kg"
    refute has_element?(view, "#continuity-warning")
  end

  test "adding and removing Steps updates the Flight Path and the Total Fuel", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    change(view, mission_params("28801", @apollo_11))

    click_add_step(view, 4)
    assert has_element?(view, "#step-4")
    # The new Step is pre-filled as "Launch - Earth", so the total includes it.
    expected = Fuel.calculate(28_801, @apollo_11 ++ [launch: :earth]).total_fuel
    assert total_fuel(view) =~ format(expected)

    click_remove_step(view, 4)
    click_remove_step(view, 0)
    refute has_element?(view, "#step-3")
    # Only land Moon, launch Moon, land Earth remain.
    expected = Fuel.calculate(28_801, Enum.drop(@apollo_11, 1)).total_fuel
    assert total_fuel(view) =~ format(expected)
  end

  test "removing every Step shows no Total Fuel and asks for a Step", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    change(view, mission_params("28801", launch: :earth))

    click_remove_step(view, 0)

    refute has_element?(view, "#step-0")
    assert has_element?(view, "#empty-flight-path")
    assert total_fuel(view) =~ "—"
  end

  test "a new Step is pre-filled with the next logical Maneuver and Planet", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    change(view, mission_params("28801", launch: :earth, land: :moon))

    click_add_step(view, 2)

    assert has_element?(view, ~s|#mission_steps_2_maneuver option[value="launch"][selected]|)
    assert has_element?(view, ~s|#mission_steps_2_planet option[value="moon"][selected]|)
    refute total_fuel(view) =~ "—"
  end

  test "an invalid Equipment Mass shows an error and no Total Fuel", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    change(view, mission_params("-10", @apollo_11))

    assert has_element?(view, "#mission-form p", "must be greater than 0")
    assert total_fuel(view) =~ "—"
  end

  test "explains Steps that need no fuel because the Equipment Mass is too small",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    change(view, mission_params(100, launch: :mars, land: :earth))
    assert total_fuel(view) =~ format(0)
    assert has_element?(view, "#zero-fuel-note")

    change(view, mission_params(28_801, @apollo_11))
    refute has_element?(view, "#zero-fuel-note")
  end

  test "warns about a Discontinuous Flight Path but still shows the Total Fuel", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    change(view, mission_params("28801", launch: :earth, land: :moon, launch: :mars))

    assert view |> element("#continuity-warning") |> render() =~
             "Step 3 launches from Mars, but the spacecraft last landed on Moon"

    refute total_fuel(view) =~ "—"
  end
end
