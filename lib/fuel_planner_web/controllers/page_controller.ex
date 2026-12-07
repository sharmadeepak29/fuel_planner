defmodule FuelPlannerWeb.PageController do
  use FuelPlannerWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
