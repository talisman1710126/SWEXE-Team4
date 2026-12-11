class Public::VisitsController < ApplicationController
  CHECK_IN_RADIUS_KM = 0.2

  before_action :require_tourist
  before_action :set_spot

  def create
    @visit = current_user.visits.find_or_create_by!(spot: @spot) { |visit| visit.status = :want_to_go }

    redirect_to public_spot_path(@spot), notice: create_notice
  rescue ActiveRecord::RecordNotUnique
    @visit = current_user.visits.find_by!(spot: @spot)
    redirect_to public_spot_path(@spot), notice: create_notice
  end

  def check_in
    coordinates = submitted_coordinates
    unless coordinates
      redirect_to public_spot_path(@spot), alert: "Your location is missing or invalid. Please try again."
      return
    end

    distance_km = Geocoder::Calculations.distance_between(
      [ @spot.latitude, @spot.longitude ],
      coordinates,
      units: :km
    )
    if distance_km > CHECK_IN_RADIUS_KM
      redirect_to public_spot_path(@spot), alert: "You must be within 200 m of this spot to check in."
      return
    end

    newly_visited = mark_visit_as_visited
    redirect_to public_spot_path(@spot), notice: check_in_notice(newly_visited)
  rescue ActiveRecord::RecordNotUnique
    @visit = current_user.visits.find_by!(spot: @spot)
    newly_visited = mark_visit_as_visited
    redirect_to public_spot_path(@spot), notice: check_in_notice(newly_visited)
  end

  def destroy
    @visit = current_user.visits.where(spot: @spot, status: :want_to_go).find_by!(spot: @spot)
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

  def create_notice
    @visit.visited? ? "This spot is already marked as visited." : "Saved to your Want to go list."
  end

  def submitted_coordinates
    latitude = parse_coordinate(params[:latitude], -90, 90)
    longitude = parse_coordinate(params[:longitude], -180, 180)
    return unless latitude && longitude

    [ latitude, longitude ]
  end

  def parse_coordinate(value, minimum, maximum)
    return unless value.is_a?(String) || value.is_a?(Numeric)

    coordinate = Float(value)
    coordinate if coordinate.finite? && coordinate.between?(minimum, maximum)
  rescue ArgumentError, TypeError
    nil
  end

  def mark_visit_as_visited
    @visit ||= current_user.visits.find_or_create_by!(spot: @spot)
    newly_visited = false

    @visit.with_lock do
      unless @visit.visited?
        @visit.update!(status: :visited, visited_at: Time.current)
        newly_visited = true
      end
    end

    newly_visited
  end

  def check_in_notice(newly_visited)
    newly_visited ? "Checked in successfully!" : "This spot is already marked as visited."
  end
end
