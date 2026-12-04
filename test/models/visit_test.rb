require "test_helper"

class VisitTest < ActiveSupport::TestCase
  test "belongs to a user and a spot" do
    visit = Visit.new(user: users(:one), spot: spots(:one))

    assert_predicate visit, :valid?
    assert_equal "want_to_go", visit.status
  end

  test "requires a user" do
    assert_not Visit.new(spot: spots(:one)).valid?
  end

  test "validates the status and unique user-spot pair" do
    visit = Visit.create!(user: users(:one), spot: spots(:one), status: :want_to_go)
    duplicate = Visit.new(user: visit.user, spot: visit.spot, status: :visited)

    assert_not duplicate.valid?
    assert duplicate.errors.of_kind?(:user_id, :taken)
    assert_not Visit.new(user: users(:two), spot: spots(:two), status: 2).valid?
  end

  test "enforces the unique user-spot pair in the database" do
    Visit.create!(user: users(:one), spot: spots(:one), status: :want_to_go)

    assert_raises(ActiveRecord::RecordNotUnique) do
      Visit.insert_all!([ { user_id: users(:one).id, spot_id: spots(:one).id, status: :visited } ])
    end
  end
end
