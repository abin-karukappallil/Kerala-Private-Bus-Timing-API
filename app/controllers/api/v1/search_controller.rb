class Api::V1::SearchController < ApplicationController
  def index
    vehicle_number = params[:vehicle_number].upcase.gsub(/\s+/, '') if params[:vehicle_number].present?

    if vehicle_number.present?
      bus_schedules = BusSchedule.where("REPLACE(vehicle_number, ' ', '') = ?", vehicle_number)
                                 .includes(routes: { schedules: :stations })
                                 .order(:id)

      if bus_schedules.present?
        full_route = bus_schedules.flat_map do |bus_schedule|
          bus_schedule.routes.sort_by(&:id).flat_map { |route| route.schedules.sort_by(&:id) }
        end.map do |schedule|
          {
            trip: schedule.trip,
            stations: schedule.stations.sort_by(&:id).map do |station|
              {
                station: station.name,
                arrivalTime: station.arrival_time,
                departureTime: station.departure_time
              }
            end
          }
        end

        render json: full_route, status: :ok
      else
        render json: { error: 'No bus found with the provided vehicle number.' }, status: :not_found
      end
    else
      render json: { error: 'Vehicle number is required.' }, status: :unprocessable_entity
    end
  end
end
