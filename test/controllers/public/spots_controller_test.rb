require "test_helper"

class Public::SpotsControllerTest < ActionDispatch::IntegrationTest
  test "root lists registered spots" do
    get root_path

    assert_response :success
    assert_select ".spot-card", count: 2
  end

  test "guests can view a spot and are prompted to log in to save it" do
    get public_spot_path(spots(:one))

    assert_response :success
    assert_select "a[href='#{new_session_path}']", text: "Log in to save this spot"
  end

  test "filters spots by category" do
    spots(:one).update!(category: :dam)

    get public_spots_path(category: "dam")

    assert_response :success
    assert_select ".spot-card", count: 1
    assert_select ".spot-card h2", text: "MyString"
  end

  test "sorts spots by distance when valid coordinates are provided" do
    nearest = spots(:one)
    farther = spots(:two)
    nearest.update!(latitude: 34.0, longitude: -118.0)
    farther.update!(latitude: 35.0, longitude: -119.0)

    get public_spots_path(latitude: 34.01, longitude: -118.01)

    assert_response :success
    assert_select ".spot-card" do |cards|
      assert_equal [ nearest.id.to_s, farther.id.to_s ], cards.map { |card| card["data-spot-id"] }
    end
    assert_select ".spot-distance", text: /\A\d+\.\d km away\z/, count: 2
  end

  test "displays distances under one kilometer in meters" do
    nearest = spots(:one)
    farther = spots(:two)
    nearest.update!(latitude: 34.0, longitude: -118.0)
    farther.update!(latitude: 34.02, longitude: -118.0)

    get public_spots_path(latitude: 34.001, longitude: -118.0)

    assert_response :success
    assert_select "[data-spot-id='#{nearest.id}'] .spot-distance", text: /\A\d+ m away\z/
    assert_select "[data-spot-id='#{farther.id}'] .spot-distance", text: /\A\d+\.\d km away\z/
  end

  test "shows stamp markers only for spots visited by the signed-in tourist" do
    sign_in_as(users(:one))
    users(:one).visits.create!(spot: spots(:one), status: :visited)
    users(:one).visits.create!(spot: spots(:two), status: :want_to_go)
    users(:two).visits.create!(spot: spots(:two), status: :visited)

    get public_spots_path

    assert_response :success
    assert_select "[data-spot-id='#{spots(:one).id}'] .stamp-badge", text: /Stamped/
    assert_select "[data-spot-id='#{spots(:two).id}'] .stamp-badge", count: 0
  end

  test "does not show stamp markers to guests" do
    get public_spots_path

    assert_response :success
    assert_select ".stamp-badge", count: 0
  end

  test "does not show stamp markers to administrators" do
    sign_in_as(users(:admin))

    get public_spots_path

    assert_response :success
    assert_select ".stamp-badge", count: 0
  end

  test "shows spot details and an embedded map" do
    get public_spot_path(spots(:one))

    assert_response :success
    assert_select "h1", text: "MyString"
    assert_select "iframe[title='Map showing MyString']"
    assert_select "a[href*='google.com/maps/search']"
  end

  test "shows an uploaded spot image" do
    spot = spots(:one)
    spot.image.attach(io: StringIO.new("sample image"), filename: "spot.jpg", content_type: "image/jpeg")

    get public_spot_path(spot)

    assert_response :success
    assert_select "img.detail-image[alt='MyString']"
  end

  test "rejects invalid coordinates" do
    get public_spots_path(latitude: 100, longitude: 0)

    assert_response :bad_request
  end
end
