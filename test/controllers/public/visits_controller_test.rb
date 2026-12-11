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

    assert_select ".visit-status", text: "Visited"
    assert_select "button", text: "Want to go", count: 0
    assert_select "button", text: "Remove from Want to go", count: 0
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

  test "requires a tourist to register a visit" do
    sign_in_as users(:admin)

    post public_spot_visit_path(spots(:one))

    assert_redirected_to public_spots_path
    assert_equal "This feature is available to tourists only.", flash[:alert]
    assert_no_difference "Visit.count" do
      post public_spot_visit_path(spots(:one))
    end
  end
end
