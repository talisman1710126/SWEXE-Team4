require "test_helper"

class Admin::SpotsControllerTest < ActionDispatch::IntegrationTest
  test "redirects guests to the login page" do
    get admin_spots_path

    assert_redirected_to new_session_path
  end

  test "rejects tourists" do
    log_in users(:one)
    get admin_spots_path

    assert_redirected_to root_path
  end

  test "admin is sent to the admin page after login" do
    log_in users(:admin)

    assert_redirected_to admin_spots_url
  end

  test "admin sees want and visit counts" do
    Visit.create!(user: users(:one), spot: spots(:one), status: :want_to_go)
    Visit.create!(user: users(:two), spot: spots(:one), status: :visited)

    log_in users(:admin)
    get admin_spots_path

    assert_response :success
    assert_select "tbody tr", count: 2
    assert_select "td", text: "2" # 行きたい数 = want_to_go 1 + visited 1
    assert_select "small", text: "※行きたい数＝現在残っている登録人数（訪問済みを含む）。登録解除された人は含みません。"
  end

  private

  def log_in(user)
    post session_path, params: { email_address: user.email_address, password: "password" }
  end
end
