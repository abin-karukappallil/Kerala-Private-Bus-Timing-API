require "json"

bus_schedules = JSON.parse(File.read(Rails.root.join("db", "data.json"))).fetch("busSchedules")

BusSchedule.transaction do
  bus_schedules.each do |bus_data|
    bus = BusSchedule.create!(vehicle_number: bus_data.fetch("Vehicle Number"))
    route_rows = bus_data.fetch("route").map { |name| { bus_schedule_id: bus.id, name: name } }
    trips = bus_data.fetch("schedule")
    next if route_rows.empty? && trips.empty?
    raise "No route for #{bus.vehicle_number}" if route_rows.empty?

    route_ids = Route.insert_all!(route_rows, returning: %w[id]).rows.flatten
    next if trips.empty?

    # The original import attaches the trips to the last route in each record.
    route_id = route_ids.max
    schedule_rows = trips.map { |trip| { route_id: route_id, trip: trip.fetch("trip") } }
    schedules = Schedule.insert_all!(schedule_rows, returning: %w[id trip]).rows
    schedule_ids = schedules.group_by(&:last).transform_values { |rows| rows.map(&:first).sort }

    stations = trips.flat_map do |trip|
      schedule_id = schedule_ids.fetch(trip.fetch("trip")).shift
      trip.fetch("stations").map do |station|
        {
          schedule_id: schedule_id,
          name: station.fetch("station"),
          arrival_time: station.fetch("arrivalTime"),
          departure_time: station.fetch("departureTime")
        }
      end
    end
    stations.each_slice(1_000) { |rows| Station.insert_all!(rows, returning: false) }
  end
end
