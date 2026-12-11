require "test_helper"

class Public::StampBooksControllerTest < ActionDispatch::IntegrationTest
  test "redirects guests to the login page" do
    get public_stamp_book_path

    assert_redirected_to new_session_path
  end

  test "redirects admins to the spot list" do
    sign_in_as users(:admin)
    get public_stamp_book_path

    assert_redirected_to public_spots_path
  end

  test "shows the number of stamps out of all spots" do
    Visit.create!(user: users(:one), spot: spots(:one), status: :visited, visited_at: Time.current)

    sign_in_as users(:one)
    get public_stamp_book_path

    assert_response :success
    assert_select ".stamp-count", text: "1 / #{Spot.count} stamps collected"
  end

  test "lists my stamps and my want-to-go spots separately" do
    Visit.create!(user: users(:one), spot: spots(:one), status: :visited, visited_at: Time.current)
    Visit.create!(user: users(:one), spot: spots(:two), status: :want_to_go)

    sign_in_as users(:one)
    get public_stamp_book_path

    assert_select ".stamp-item", count: 1
    assert_select ".stamp-item a[href='#{public_spot_path(spots(:one))}']"
    assert_select ".want-item", count: 1
    assert_select ".want-item a[href='#{public_spot_path(spots(:two))}']"
  end

  test "does not show other users' visits" do
    Visit.create!(user: users(:two), spot: spots(:one), status: :visited, visited_at: Time.current)
    Visit.create!(user: users(:two), spot: spots(:two), status: :want_to_go)

    sign_in_as users(:one)
    get public_stamp_book_path

    assert_select ".stamp-count", text: "0 / #{Spot.count} stamps collected"
    assert_select ".stamp-item", count: 0
    assert_select ".want-item", count: 0
    assert_select ".empty-state", count: 2
  end

  test "tourists see the My Stamps link in the navigation" do
    sign_in_as users(:one)
    get root_path

    assert_select "nav a[href='#{public_stamp_book_path}']", text: "My Stamps"
  end

  test "admins do not see the My Stamps link" do
    sign_in_as users(:admin)
    get admin_spots_path

    assert_select "nav a[href='#{public_stamp_book_path}']", count: 0
  end
end
