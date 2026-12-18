require "test_helper"

class SpotValidationTest < ActiveSupport::TestCase
  setup do
    @spot = spots(:one).dup
  end

  test "fixture spot is valid" do
    assert @spot.valid?, @spot.errors.full_messages.join(", ")
  end

  test "requires name_ja, name_en, category, latitude and longitude" do
    %i[name_ja name_en category latitude longitude].each do |attribute|
      spot = spots(:one).dup
      spot.public_send("#{attribute}=", nil)

      assert_not spot.valid?, "#{attribute} が空でも保存できてしまう"
      assert spot.errors.of_kind?(attribute, :blank), "#{attribute} に blank のエラーが出ない"
    end
  end

  test "rejects a category outside the list" do
    @spot.category = "volcano"

    assert_not @spot.valid?
    assert @spot.errors.of_kind?(:category, :inclusion)
  end

  test "rejects latitude outside -90 to 90" do
    @spot.latitude = 100
    assert_not @spot.valid?
    assert @spot.errors.of_kind?(:latitude, :less_than_or_equal_to)

    @spot.latitude = -90.1
    assert_not @spot.valid?
    assert @spot.errors.of_kind?(:latitude, :greater_than_or_equal_to)
  end

  test "rejects longitude outside -180 to 180" do
    @spot.longitude = 200
    assert_not @spot.valid?
    assert @spot.errors.of_kind?(:longitude, :less_than_or_equal_to)

    @spot.longitude = -180.1
    assert_not @spot.valid?
    assert @spot.errors.of_kind?(:longitude, :greater_than_or_equal_to)
  end

  test "accepts the boundary values" do
    @spot.latitude = 90
    @spot.longitude = -180

    assert @spot.valid?, @spot.errors.full_messages.join(", ")
  end
end
