require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "shows the sign up form" do
    get new_registration_path

    assert_response :success
  end

  test "signs up as a tourist even if role is sent" do
    assert_difference("User.count", 1) do
      post registration_path, params: { user: {
        name: "Sarah", email_address: "sarah@example.com",
        password: "password123", password_confirmation: "password123", role: "admin"
      } }
    end

    assert_redirected_to root_path
    assert_predicate User.find_by!(email_address: "sarah@example.com"), :tourist?
  end

  test "does not sign up with a short password" do
    assert_no_difference("User.count") do
      post registration_path, params: { user: {
        name: "Sarah", email_address: "sarah@example.com",
        password: "short", password_confirmation: "short"
      } }
    end

    assert_response :unprocessable_content
  end
end
