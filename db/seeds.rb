require 'json'

bus_schedules = JSON.parse(File.read(Rails.root.join('db', 'data.json'))).fetch('busSchedules')

BusSchedule.transaction do
  bus_schedules.each do |bus_schedule_data|
    bus_schedule = BusSchedule.create!(vehicle_number: bus_schedule_data.fetch('Vehicle Number'))
    routes = bus_schedule_data.fetch('route').map do |route_name|
      bus_schedule.routes.create!(name: route_name)
    end

    bus_schedule_data.fetch('schedule').each do |schedule_data|
      schedule = routes.fetch(-1).schedules.create!(trip: schedule_data.fetch('trip'))

      schedule_data.fetch('stations').each do |station_data|
        schedule.stations.create!(
          name: station_data.fetch('station'),
          arrival_time: station_data.fetch('arrivalTime'),
          departure_time: station_data.fetch('departureTime')
        )
      end
    end
  end
end
