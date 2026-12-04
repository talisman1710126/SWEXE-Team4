class Public::VisitsController < ApplicationController
  before_action :require_tourist
  before_action :set_spot

  def create
    @visit = current_user.visits.find_or_create_by!(spot: @spot) do |visit|
      visit.status = :want_to_go
    end

    notice = if @visit.visited?
      "This spot is already marked as visited."
    else
      "Saved to your Want to go list."
    end

    redirect_to public_spot_path(@spot), notice: notice
  end

  def destroy
    @visit = current_user.visits.where(spot: @spot, status: :want_to_go).find(params[:id])
    @visit.destroy!

    redirect_to public_spot_path(@spot), notice: "Removed from your Want to go list."
  end

  private

  def require_tourist
    return if current_user.tourist?

    redirect_to public_spots_path, alert: "This feature is available to tourists only."
  end

  def set_spot
    @spot = Spot.find(params[:spot_id])
  end
end
