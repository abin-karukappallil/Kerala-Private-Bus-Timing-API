require 'time'

class Api::V1::SchedulesController < ApplicationController
  def index
    departure_station = params[:departure]&.upcase
    destination_station = params[:destination]&.upcase

    time = params[:time].present? ? Time.parse(params[:time]) : nil
    exclude = params[:restrict]&.downcase == 'true'

    unless departure_station && destination_station
      return render json: { error: 'Departure and destination stations are required. ' }, status: :unprocessable_entity
    end

    schedules = Schedule.where(id: matching_schedule_ids(departure_station))
                        .where(id: matching_schedule_ids(destination_station))
                        .includes(:stations, route: :bus_schedule)

    trips = schedules.filter_map do |schedule|
      stations = schedule.stations.sort_by(&:id)
      departure_index = stations.index do |station|
        station_matches?(station, departure_station) && (!time || Time.parse(station.departure_time) >= time)
      end
      next unless departure_index

      destination_index = ((departure_index + 1)...stations.length).find do |index|
        station_matches?(stations[index], destination_station)
      end
      next unless destination_index

      departure_time = Time.parse(stations[departure_index].departure_time)
      stations = stations[departure_index..destination_index] if exclude
      trip_data = {
        vehicle_number: schedule.route.bus_schedule.vehicle_number,
        trip: schedule.trip,
        stations: stations.map do |station|
          {
            station: station.name,
            arrivalTime: station.arrival_time,
            departureTime: station.departure_time
          }
        end
      }
      [departure_time, trip_data]
    end

    render json: trips.sort_by(&:first).map(&:last), status: :ok
  end

  private

  def matching_schedule_ids(name)
    prefix = ActiveRecord::Base.sanitize_sql_like(name, '!')
    Station.where("name = :name OR name LIKE :prefix ESCAPE '!'", name: name, prefix: "#{prefix} %")
           .select(:schedule_id)
  end

  def station_matches?(station, name)
    station_name = station.name&.upcase
    station_name && (station_name == name || station_name.start_with?("#{name} "))
  end
end
