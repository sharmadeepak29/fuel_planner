# Fuel Planner

A Phoenix LiveView app that calculates the fuel a spacecraft needs to fly an
interplanetary **Flight Path**: a sequence of launches from and landings on
Earth, the Moon and Mars. The fuel figures update live as you change the
**Equipment Mass** or add, change and remove **Steps**.

Domain terms (Flight Path, Step, Maneuver, Fuel Requirement, …) are defined in
[GLOSSARY.md](./GLOSSARY.md) and used consistently in the code and UI.

## Running it

Requires Erlang/OTP 27 and Elixir 1.18 (see `.tool-versions`). No database is needed.

```sh
mix setup        # fetch deps, install and build assets
mix phx.server   # then open http://localhost:4000
```

## Tests and checks

```sh
mix test         # unit tests for the calculation plus LiveView tests
mix precommit    # compile with warnings as errors, format, credo --strict, test
```

CI (`.github/workflows/ci.yml`) runs the same checks on every push and pull request.

## How fuel is calculated

Each Maneuver burns fuel according to the Planet's gravity (rounded down):

| Maneuver | Formula                           |
| -------- | --------------------------------- |
| Launch   | `mass * gravity * 0.042 - 33`     |
| Land     | `mass * gravity * 0.033 - 42`     |

**Fuel has mass too.** The fuel for a Maneuver needs Additional Fuel to carry
it, calculated with the same formula, until the Additional Fuel is zero or
less. Landing the Apollo 11 CSM (28,801 kg) on Earth:

```
9278 + 2960 + 915 + 254 + 40 = 13,447 kg
```

**Earlier Steps carry the fuel for later Steps.** The fuel for the trip home has
to be on board at launch, so the calculation runs **from the last Step back to the
first**, adding each Step's fuel to the mass the previous Step has to move. For
Apollo 11 (launch Earth, land Moon, launch Moon, land Earth):

| Step | Maneuver      | Mass it moves (kg)                 | Fuel Requirement (kg) |
| ---- | ------------- | ---------------------------------- | --------------------- |
| 4    | Land Earth    | 28,801                             | 13,447                |
| 3    | Launch Moon   | 28,801 + 13,447                    | 3,001                 |
| 2    | Land Moon     | 28,801 + 13,447 + 3,001            | 2,462                 |
| 1    | Launch Earth  | 28,801 + 13,447 + 3,001 + 2,462    | 32,988                |
|      | **Total Fuel**|                                    | **51,898**            |

The app also warns, without blocking the calculation, when a Flight Path
**cannot physically be flown**: launches and landings that don't alternate, or a launch
from a different Planet than the last landing.

## Code map

| Module                                  | Responsibility                                               |
| --------------------------------------- | ------------------------------------------------------------ |
| `FuelPlanner.Planet`                    | Supported Planets and their gravity                          |
| `FuelPlanner.Fuel`                      | Pure fuel calculation (per Step and for a whole Flight Path) |
| `FuelPlanner.FlightPath`                | Maneuvers and the continuity check                           |
| `FuelPlanner.Missions`                  | Context: validates user input and summarises a mission       |
| `FuelPlanner.Missions.Mission` / `Step` | Embedded schemas (no database) with changesets               |
| `FuelPlannerWeb.MissionLive`            | The single LiveView page                                     |
| `FuelPlannerWeb.MissionComponents`      | Step row, fuel summary and continuity warning components     |
