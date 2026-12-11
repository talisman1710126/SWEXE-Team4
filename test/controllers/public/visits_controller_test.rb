require "test_helper"

class Public::VisitsControllerTest < ActionDispatch::IntegrationTest
  test "creates a want-to-go visit and shows the saved state" do
    sign_in_as users(:one)

    get public_spot_path(spots(:one))
    assert_select "button", text: "Want to go"

    assert_difference -> { Visit.where(user: users(:one), spot: spots(:one)).count }, 1 do
      post public_spot_visit_path(spots(:one))
    end

    visit = Visit.find_by!(user: users(:one), spot: spots(:one))
    assert_predicate visit, :want_to_go?
    assert_redirected_to public_spot_path(spots(:one))
    assert_equal "Saved to your Want to go list.", flash[:notice]

    get public_spot_path(spots(:one))

    assert_response :success
    assert_select ".visit-status", text: "Saved"
    assert_select "button", text: "Remove from Want to go"
  end

  test "does not duplicate an existing visit" do
    sign_in_as users(:one)
    existing_visit = Visit.create!(user: users(:one), spot: spots(:one), status: :want_to_go)

    assert_no_difference "Visit.count" do
      post public_spot_visit_path(spots(:one))
    end

    assert_equal existing_visit, Visit.find_by!(user: users(:one), spot: spots(:one))
  end

  test "does not change an existing visited record when registering" do
    sign_in_as users(:one)
    visited = Visit.create!(user: users(:one), spot: spots(:one), status: :visited, visited_at: 1.day.ago)

    assert_no_difference "Visit.count" do
      post public_spot_visit_path(spots(:one))
    end

    assert_equal "visited", visited.reload.status
    assert_equal "This spot is already marked as visited.", flash[:notice]

    get public_spot_path(spots(:one))

    assert_select ".visit-status", text: "Checked in!"
    assert_select "button", text: "Want to go", count: 0
    assert_select "button", text: "Remove from Want to go", count: 0
  end

  test "checks in when less than 200 meters away" do
    sign_in_as users(:one)
    spot = spots(:one)
    spot.update!(latitude: 0, longitude: 0)
    latitude, longitude = Geocoder::Calculations.endpoint([ 0, 0 ], 0, 0.199, units: :km)

    assert_difference "Visit.count", 1 do
      post check_in_public_spot_visit_path(spot), params: { latitude: latitude, longitude: longitude }
    end

    assert_predicate Visit.find_by!(user: users(:one), spot: spot), :visited?
  end

  test "rejects check-in 201 meters away" do
    sign_in_as users(:one)
    spot = spots(:one)
    spot.update!(latitude: 0, longitude: 0)
    latitude, longitude = Geocoder::Calculations.endpoint([ 0, 0 ], 0, 0.201, units: :km)

    assert_no_difference "Visit.count" do
      post check_in_public_spot_visit_path(spot), params: { latitude: latitude, longitude: longitude }
    end

    assert_redirected_to public_spot_path(spot)
    assert_equal "You must be within 200 m of this spot to check in.", flash[:alert]
  end

  test "rejects missing and invalid check-in coordinates" do
    sign_in_as users(:one)
    spot = spots(:one)
    spot.update!(latitude: 0, longitude: 0)
    invalid_coordinates = [
      { latitude: 0 },
      { latitude: "not-a-number", longitude: 0 },
      { latitude: 91, longitude: 0 },
      { latitude: 0, longitude: "NaN" }
    ]

    invalid_coordinates.each do |coordinates|
      assert_no_difference "Visit.count" do
        post check_in_public_spot_visit_path(spot), params: coordinates
      end

      assert_redirected_to public_spot_path(spot)
      assert_equal "Your location is missing or invalid. Please try again.", flash[:alert]
    end
  end

  test "updates a want-to-go visit instead of creating another visit" do
    sign_in_as users(:one)
    spot = spots(:one)
    spot.update!(latitude: 0, longitude: 0)
    wanted = Visit.create!(user: users(:one), spot: spot, status: :want_to_go)

    assert_no_difference "Visit.count" do
      post check_in_public_spot_visit_path(spot), params: { latitude: 0, longitude: 0 }
    end

    assert_equal wanted, Visit.find_by!(user: users(:one), spot: spot)
    wanted.reload
    assert_predicate wanted, :visited?
    assert_not_nil wanted.visited_at
  end

  test "does not change the timestamp of an already visited record" do
    sign_in_as users(:one)
    spot = spots(:one)
    spot.update!(latitude: 0, longitude: 0)
    visited_at = 1.day.ago.change(usec: 0)
    visited = Visit.create!(user: users(:one), spot: spot, status: :visited, visited_at: visited_at)

    assert_no_difference "Visit.count" do
      post check_in_public_spot_visit_path(spot), params: { latitude: 0, longitude: 0 }
    end

    assert_equal visited_at, visited.reload.visited_at
    assert_equal "This spot is already marked as visited.", flash[:notice]
  end

  test "shows the check-in form only until the spot is visited" do
    sign_in_as users(:one)
    spot = spots(:one)

    get public_spot_path(spot)
    assert_select "button", text: "Use my location"
    assert_select "button", text: "Check in", disabled: true

    Visit.create!(user: users(:one), spot: spot, status: :visited, visited_at: Time.current)
    get public_spot_path(spot)

    assert_select ".visit-status", text: "Checked in!"
    assert_select "button", text: "Check in", count: 0
    assert_select "p", text: /Visited on/
  end

  test "renders visited timestamps in Tokyo time" do
    sign_in_as users(:one)
    spot = spots(:one)
    Visit.create!(
      user: users(:one),
      spot: spot,
      status: :visited,
      visited_at: Time.utc(2026, 12, 10, 23, 0, 0)
    )

    get public_spot_path(spot)

    assert_response :success
    assert_select "p", text: "Visited on December 11, 2026 at 08:00"
  end

  test "removes only the signed-in user's want-to-go visit" do
    sign_in_as users(:one)
    wanted = Visit.create!(user: users(:one), spot: spots(:one), status: :want_to_go)
    visited = Visit.create!(user: users(:two), spot: spots(:one), status: :visited)

    assert_difference "Visit.count", -1 do
      delete public_spot_visit_path(spots(:one))
    end

    assert_not Visit.exists?(wanted.id)
    assert_equal "visited", visited.reload.status
    assert_redirected_to public_spot_path(spots(:one))
    assert_equal "Removed from your Want to go list.", flash[:notice]
  end

  test "cannot remove a visited record" do
    sign_in_as users(:one)
    visited = Visit.create!(user: users(:one), spot: spots(:one), status: :visited)

    assert_no_difference "Visit.count" do
      delete public_spot_visit_path(spots(:one))
    end

    assert_response :not_found
    assert_equal "visited", visited.reload.status
  end

  test "cannot remove another user's want-to-go visit" do
    sign_in_as users(:one)
    wanted = Visit.create!(user: users(:two), spot: spots(:one), status: :want_to_go)

    delete public_spot_visit_path(spots(:one))

    assert_response :not_found
    assert_equal "want_to_go", wanted.reload.status
  end

  test "redirects guests to sign in before registering a visit" do
    assert_no_difference "Visit.count" do
      post public_spot_visit_path(spots(:one))
    end

    assert_redirected_to new_session_path
  end

  test "redirects guests to sign in before checking in" do
    assert_no_difference "Visit.count" do
      post check_in_public_spot_visit_path(spots(:one)), params: { latitude: 9.99, longitude: 9.99 }
    end

    assert_redirected_to new_session_path
  end

  test "requires a tourist to register a visit" do
    sign_in_as users(:admin)

    post public_spot_visit_path(spots(:one))

    assert_redirected_to public_spots_path
    assert_equal "This feature is available to tourists only.", flash[:alert]
    assert_no_difference "Visit.count" do
      post public_spot_visit_path(spots(:one))
    end
  end

  test "requires a tourist to check in" do
    sign_in_as users(:admin)

    assert_no_difference "Visit.count" do
      post check_in_public_spot_visit_path(spots(:one)), params: { latitude: 9.99, longitude: 9.99 }
    end

    assert_redirected_to public_spots_path
    assert_equal "This feature is available to tourists only.", flash[:alert]
  end
end
