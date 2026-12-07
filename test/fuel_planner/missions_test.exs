defmodule FuelPlanner.MissionsTest do
  use ExUnit.Case, async: true

  alias FuelPlanner.Missions
  alias FuelPlanner.Missions.Mission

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
        Missions.change_mission(%Mission{}, %{
          "equipment_mass" => "28801",
          "steps" => @apollo_11_steps
        })

      assert changeset.valid?
    end

    for mass <- ["0", "-5", "abc", "12.5", ""] do
      test "rejects Equipment Mass #{inspect(mass)}" do
        changeset = Missions.change_mission(%Mission{}, %{"equipment_mass" => unquote(mass)})

        assert %{equipment_mass: [_message]} = errors_on(changeset)
      end
    end

    test "rejects a Flight Path with no Steps" do
      changeset =
        Missions.change_mission(%Mission{}, %{"equipment_mass" => "1000", "steps_drop" => ["0"]})

      assert %{steps: ["add at least one Step"]} = errors_on(changeset)
    end

    test "rejects Steps with missing or unknown Maneuvers and Planets" do
      changeset =
        Missions.change_mission(%Mission{}, %{
          "equipment_mass" => "1000",
          "steps" => [%{"maneuver" => "", "planet" => "pluto"}]
        })

      assert %{steps: [%{maneuver: ["can't be blank"], planet: ["is invalid"]}]} =
               errors_on(changeset)
    end
  end

  describe "adding a Step" do
    defp add_step_after(steps) do
      Missions.change_mission(%Mission{}, %{
        "equipment_mass" => "28801",
        "steps" =>
          steps |> Enum.with_index() |> Map.new(fn {step, i} -> {to_string(i), step} end),
        "steps_sort" => Enum.map(0..(length(steps) - 1)//1, &to_string/1) ++ ["new"]
      })
    end

    defp last_step(changeset) do
      changeset |> Ecto.Changeset.apply_changes() |> Map.fetch!(:steps) |> List.last()
    end

    test "after a landing, the new Step launches from the same Planet" do
      changeset = add_step_after(Enum.take(@apollo_11_steps, 2))

      assert %{maneuver: :launch, planet: :moon} = last_step(changeset)
      assert changeset.valid?
    end

    test "after a launch, the new Step is a landing with the Planet left to choose" do
      changeset = add_step_after(Enum.take(@apollo_11_steps, 1))

      assert %{maneuver: :land, planet: nil} = last_step(changeset)
      refute changeset.valid?
    end

    test "into an empty Flight Path, the new Step is blank" do
      assert %{maneuver: nil, planet: nil} = last_step(add_step_after([]))
    end

    test "existing Steps are not changed" do
      changeset =
        Missions.change_mission(%Mission{}, %{
          "equipment_mass" => "28801",
          "steps" => %{"0" => %{"maneuver" => "land", "planet" => "moon"}, "1" => %{}},
          "steps_sort" => ["0", "1"]
        })

      assert %{maneuver: nil, planet: nil} = last_step(changeset)
    end
  end

  describe "summarize/1" do
    test "calculates Total Fuel, per-Step Fuel Requirements and continuity for a valid mission" do
      changeset =
        Missions.change_mission(%Mission{}, %{
          "equipment_mass" => "28801",
          "steps" => @apollo_11_steps
        })

      assert {:ok, summary} = Missions.summarize(changeset)
      assert summary.total_fuel == 51_898
      assert length(summary.fuel_requirements) == 4
      assert summary.continuity == :continuous
    end

    test "returns :error while the mission is invalid" do
      assert Missions.summarize(Missions.change_mission(%Mission{}, %{"equipment_mass" => "0"})) ==
               :error
    end
  end
end
