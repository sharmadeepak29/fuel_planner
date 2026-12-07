defmodule FuelPlanner.MissionsTest do
  use ExUnit.Case, async: true

  alias FuelPlanner.Missions

  @apollo_11_steps [
    %{"maneuver" => "launch", "planet" => "earth"},
    %{"maneuver" => "land", "planet" => "moon"},
    %{"maneuver" => "launch", "planet" => "moon"},
    %{"maneuver" => "land", "planet" => "earth"}
  ]

  defp errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, _opts} -> message end)
  end

  describe "new_mission/0" do
    test "starts with a blank Equipment Mass and one blank Step" do
      mission = Missions.new_mission()

      assert mission.equipment_mass == nil
      assert [%{maneuver: nil, planet: nil}] = mission.steps
    end
  end

  describe "change_mission/2" do
    test "accepts a positive whole Equipment Mass and valid Steps" do
      changeset =
        Missions.change_mission(%{"equipment_mass" => "28801", "steps" => @apollo_11_steps})

      assert changeset.valid?
    end

    for mass <- ["0", "-5", "abc", "12.5", ""] do
      test "rejects Equipment Mass #{inspect(mass)}" do
        changeset = Missions.change_mission(%{"equipment_mass" => unquote(mass)})

        assert %{equipment_mass: [_message]} = errors_on(changeset)
      end
    end

    test "rejects Steps with missing or unknown Maneuvers and Planets" do
      changeset =
        Missions.change_mission(%{
          "equipment_mass" => "1000",
          "steps" => [%{"maneuver" => "", "planet" => "pluto"}]
        })

      assert %{steps: [%{maneuver: ["can't be blank"], planet: ["is invalid"]}]} =
               errors_on(changeset)
    end
  end

  describe "summarize/1" do
    test "calculates Total Fuel, per-Step Fuel Requirements and continuity for a valid mission" do
      changeset =
        Missions.change_mission(%{"equipment_mass" => "28801", "steps" => @apollo_11_steps})

      assert {:ok, summary} = Missions.summarize(changeset)
      assert summary.total_fuel == 51_898
      assert length(summary.fuel_requirements) == 4
      assert summary.continuity == :continuous
    end

    test "returns :error while the mission is invalid" do
      assert Missions.summarize(Missions.change_mission(%{"equipment_mass" => "0"})) == :error
    end
  end
end
