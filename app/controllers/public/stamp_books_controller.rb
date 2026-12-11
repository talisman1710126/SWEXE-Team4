class Public::StampBooksController < ApplicationController
  # ログイン必須（allow_unauthenticated_access を付けていないので、未ログインならログイン画面へ）
  before_action :require_tourist

  def show
    # 自分の Visit だけを、スポットと一緒に1回で読み込む（N+1 を防ぐ）
    visits = current_user.visits.includes(:spot)

    @stamps = visits.visited.order(visited_at: :desc)     # スタンプ一覧（新しい順）
    @wants  = visits.want_to_go.order(created_at: :desc)  # 行きたいリスト（登録が新しい順）
    @total_spots = Spot.count                             # 全スポット数
  end

  private

  # スタンプ帳は観光客向けの画面なので、管理者は一覧へ戻す
  def require_tourist
    return if current_user.tourist?

    redirect_to public_spots_path, alert: "This feature is available to tourists only."
  end
end
