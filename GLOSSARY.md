# Interplanetary Fuel Planning

Calculates how much fuel a spacecraft needs to fly a sequence of launches and landings across planets of the Solar System.

## Mission

**Mission**:
A spacecraft's Equipment Mass together with the Flight Path it will fly; the thing fuel is planned for.
_Avoid_: Trip, journey, flight plan

**Flight Path**:
The ordered sequence of Steps a spacecraft performs, first to last.
_Avoid_: Route, itinerary, sequence of actions

**Step**:
One Maneuver performed at one Planet, e.g. "Launch – Earth".
_Avoid_: Action, leg, stage

**Maneuver**:
The kind of Step: either a launch from a Planet or a landing on a Planet.
_Avoid_: Action, operation

**Planet**:
A body the spacecraft can launch from or land on, characterised by its surface gravity. Earth, Moon and Mars are supported (the Moon counts as a Planet here).
_Avoid_: Body, destination, location

**Continuous Flight Path**:
A Flight Path whose launches and landings alternate, with every launch made from the Planet of the landing just before it (the first Step may launch from anywhere).
_Avoid_: Valid path, consistent route

**Discontinuous Flight Path**:
A Flight Path that is not continuous; it can still have its fuel calculated, but cannot physically be flown.
_Avoid_: Invalid path, broken route

**Equipment Mass**:
The mass of the spacecraft without any fuel, in whole kilograms.
_Avoid_: Weight, spacecraft mass, ship mass, dry mass

## Fuel

**Fuel Requirement**:
The fuel needed to perform a single Step, including the extra fuel needed to carry that fuel, and given everything the spacecraft carries at that point (Equipment Mass plus fuel for all later Steps). Never negative; zero when the formula yields zero or less.
_Avoid_: Step fuel, fuel cost

**Additional Fuel**:
The extra fuel needed to carry a given amount of fuel through a Maneuver; the repeating part of a Fuel Requirement.
_Avoid_: Extra fuel, fuel-for-fuel

**Total Fuel**:
The fuel that must be loaded before the first Step for the whole Flight Path to be completed; the sum of all Fuel Requirements.
_Avoid_: Mission fuel, required fuel
