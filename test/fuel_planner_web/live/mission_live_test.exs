defmodule FuelPlannerWeb.MissionLiveTest do
  use FuelPlannerWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]

  # Builds the params a browser sends for a mission form with the given Steps.
  defp mission_params(mass, steps) do
    indexed = Enum.with_index(steps)

    %{
      mission: %{
        equipment_mass: mass,
        steps_sort: Enum.map(indexed, fn {_step, index} -> to_string(index) end),
        steps:
          Map.new(indexed, fn {{maneuver, planet}, index} ->
            {to_string(index), %{maneuver: maneuver, planet: planet}}
          end)
      }
    }
  end

  defp change(view, params), do: view |> form("#mission-form") |> render_change(params)

  test "starts with a blank mass, one blank Step and no total", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#step-0")
    refute has_element?(view, "#step-1")
    assert view |> element("#total-fuel") |> render() =~ "—"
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

    assert view |> element("#total-fuel") |> render() =~ "51,898 kg"
    assert view |> element("#step-fuel-3") |> render() =~ "13,447 kg"
    refute has_element?(view, "#continuity-warning")
  end

  test "adding and removing Steps updates the Flight Path and the total", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    change(view, mission_params("28801", @apollo_11))

    change(view, %{mission: %{steps_sort: ["0", "1", "2", "3", "new"]}})
    assert has_element?(view, "#step-4")
    # The new Step is pre-filled as "Launch - Earth", so the total includes it.
    expected = FuelPlanner.Fuel.calculate(28_801, @apollo_11 ++ [launch: :earth]).total_fuel
    assert view |> element("#total-fuel") |> render() =~ format(expected)

    change(view, %{mission: %{steps_drop: ["4", "0"]}})
    refute has_element?(view, "#step-3")
    # Only land Moon, launch Moon, land Earth remain.
    expected = FuelPlanner.Fuel.calculate(28_801, Enum.drop(@apollo_11, 1)).total_fuel
    assert view |> element("#total-fuel") |> render() =~ format(expected)
  end

  test "a new Step is pre-filled with the next logical Maneuver and Planet", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")
    change(view, mission_params("28801", launch: :earth, land: :moon))

    change(view, %{mission: %{steps_sort: ["0", "1", "new"]}})

    assert has_element?(view, ~s|#mission_steps_2_maneuver option[value="launch"][selected]|)
    assert has_element?(view, ~s|#mission_steps_2_planet option[value="moon"][selected]|)
    refute view |> element("#total-fuel") |> render() =~ "—"
  end

  test "an invalid mass shows an error and no total", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    html = change(view, mission_params("-10", @apollo_11))

    assert html =~ "must be greater than 0"
    assert view |> element("#total-fuel") |> render() =~ "—"
  end

  test "warns about a Discontinuous Flight Path but still shows the total", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    change(view, mission_params("28801", launch: :earth, land: :moon, launch: :mars))

    assert view |> element("#continuity-warning") |> render() =~
             "Step 3 launches from Mars, but the spacecraft last landed on Moon"

    refute view |> element("#total-fuel") |> render() =~ "—"
  end

  defp format(kg), do: FuelPlannerWeb.MissionComponents.format_kg(kg)
end
