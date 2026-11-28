require "test_helper"

class ScheduleSearchTest < ActionDispatch::IntegrationTest
  test "vehicle search includes trips from every matching registration" do
    create_trip("KL36 A 7006", 1, ["VAIKOM", "KALOOR"])
    create_trip("KL 36 A 7006", 1, ["KOTTAYAM", "KALOOR"])

    get api_v1_search_index_path, params: { vehicle_number: "kl36a7006" }

    assert_response :success
    assert_equal ["VAIKOM", "KOTTAYAM"], response.parsed_body.map { |trip| trip.fetch("stations").first.fetch("station") }
  end

  test "station search finds the destination after departure on a loop" do
    create_trip("KL 04 R 2772", 15, ["VYTTILA", "KADAVANTHRA JN.", "PALARIVATTOM JUNCTION", "VYTTILA CLOCKWISE"])
    create_trip("KL 04 R 2772", 16, ["VYTTILA", "KADAVANTHRA JN."])

    get api_v1_schedules_path, params: { departure: "kadavanthra", destination: "vyttila", restrict: true }

    assert_response :success
    trip = response.parsed_body.sole
    assert_equal 15, trip.fetch("trip")
    assert_equal ["KADAVANTHRA JN.", "PALARIVATTOM JUNCTION", "VYTTILA CLOCKWISE"], station_names(trip)
  end

  test "station search can use a later departure on the same trip" do
    create_trip("KL 39 A 8595", 9, ["EROOR", "TRIPUNITHURA", "EROOR JN", "TRIPUNITHURA C"])

    get api_v1_schedules_path, params: { departure: "eroor", destination: "tripunithura", time: "08:30", restrict: true }

    assert_response :success
    assert_equal ["EROOR JN", "TRIPUNITHURA C"], station_names(response.parsed_body.sole)
  end

  private

  def create_trip(vehicle_number, trip, names)
    bus = BusSchedule.create!(vehicle_number: vehicle_number)
    schedule = bus.routes.create!(name: names.last).schedules.create!(trip: trip)
    names.each_with_index do |name, index|
      time = format("%02d:00 am", 7 + index)
      schedule.stations.create!(name: name, arrival_time: time, departure_time: time)
    end
  end

  def station_names(trip)
    trip.fetch("stations").map { |station| station.fetch("station") }
  end
end
