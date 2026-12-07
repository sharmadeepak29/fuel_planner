defmodule FuelPlanner.PlanetTest do
  use ExUnit.Case, async: true

  alias FuelPlanner.Planet

  test "supports Earth, Moon and Mars with their surface gravity" do
    assert Planet.all() == [:earth, :moon, :mars]
    assert Planet.gravity(:earth) == 9.807
    assert Planet.gravity(:moon) == 1.62
    assert Planet.gravity(:mars) == 3.711
  end

  test "has a human-readable name" do
    assert Planet.name(:moon) == "Moon"
  end
end
