defmodule FuelPlanner.FuelTest do
  use ExUnit.Case, async: true

  alias FuelPlanner.Fuel

  @apollo_11 [launch: :earth, land: :moon, launch: :moon, land: :earth]
  @mars_mission [launch: :earth, land: :mars, launch: :mars, land: :earth]
  @passenger_ship [
    launch: :earth,
    land: :moon,
    launch: :moon,
    land: :mars,
    launch: :mars,
    land: :earth
  ]

  describe "fuel_requirement/3" do
    test "includes the additional fuel needed to carry the fuel (Apollo 11 CSM landing on Earth)" do
      # 9278 + 2960 + 915 + 254 + 40
      assert Fuel.fuel_requirement(:land, :earth, 28_801) == 13_447
    end

    test "uses the launch formula for launches" do
      # 28801 * 9.807 * 0.042 - 33 = 11829, then additional fuel on top
      assert Fuel.fuel_requirement(:launch, :earth, 28_801) > 11_829
    end

    test "is zero when the formula yields zero or less" do
      assert Fuel.fuel_requirement(:land, :moon, 100) == 0
      assert Fuel.fuel_requirement(:launch, :moon, 1) == 0
    end
  end

  describe "calculate/2" do
    test "Apollo 11 mission" do
      assert %{total_fuel: 51_898} = Fuel.calculate(28_801, @apollo_11)
    end

    test "Mars mission" do
      assert %{total_fuel: 33_388} = Fuel.calculate(14_606, @mars_mission)
    end

    test "Passenger ship mission" do
      assert %{total_fuel: 212_161} = Fuel.calculate(75_432, @passenger_ship)
    end

    test "returns one Fuel Requirement per Step, in Flight Path order, summing to the total" do
      %{total_fuel: total, fuel_requirements: requirements} = Fuel.calculate(28_801, @apollo_11)

      assert length(requirements) == length(@apollo_11)
      assert Enum.sum(requirements) == total
      # The last Step only carries the Equipment Mass.
      assert List.last(requirements) == 13_447
    end

    test "earlier Steps carry the fuel needed for later Steps" do
      %{fuel_requirements: [first_landing | _]} =
        Fuel.calculate(28_801, land: :earth, land: :earth)

      assert first_landing > Fuel.fuel_requirement(:land, :earth, 28_801)
    end

    test "an empty Flight Path needs no fuel" do
      assert Fuel.calculate(28_801, []) == %{total_fuel: 0, fuel_requirements: []}
    end
  end
end
