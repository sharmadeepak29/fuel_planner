defmodule FuelPlanner.FlightPathTest do
  use ExUnit.Case, async: true

  alias FuelPlanner.FlightPath

  describe "continuity/1" do
    test "a round trip that alternates and launches from where it landed is continuous" do
      assert FlightPath.continuity(launch: :earth, land: :moon, launch: :moon, land: :earth) ==
               :continuous
    end

    test "empty and single-Step Flight Paths are continuous" do
      assert FlightPath.continuity([]) == :continuous
      assert FlightPath.continuity(land: :mars) == :continuous
    end

    test "reports the first Step that repeats the previous Maneuver" do
      assert FlightPath.continuity(launch: :earth, launch: :moon, land: :mars) ==
               {:discontinuous, 2, :repeated_maneuver}
    end

    test "reports the first launch from a Planet other than the last landing" do
      assert FlightPath.continuity(launch: :earth, land: :moon, launch: :mars) ==
               {:discontinuous, 3, {:launched_elsewhere, :moon, :mars}}
    end
  end
end
