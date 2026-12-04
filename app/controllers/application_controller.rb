class ApplicationController < ActionController::Base
  include Authentication
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_user

  private

  # ログインしていれば User、していなければ nil を返す（ビューからも使える）
  def current_user
    resume_session&.user
  end

  # 管理画面用：管理者以外はトップへ戻す
  def require_admin
    redirect_to root_path, alert: "管理者のみアクセスできます" unless current_user&.admin?
  end

  # ログイン後の行き先：管理者は管理画面、観光客はスポット一覧（ページ遷移図のとおり）
  def after_authentication_url
    session.delete(:return_to_after_authenticating) ||
      (current_user&.admin? ? admin_spots_url : root_url)
  end
end
