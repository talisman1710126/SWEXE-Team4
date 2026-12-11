import { Controller } from "@hotwired/stimulus"

const CHECK_IN_RADIUS_METERS = 200
const EARTH_RADIUS_METERS = 6_371_000

export default class extends Controller {
  static targets = ["locationButton", "submitButton", "latitude", "longitude", "status"]
  static values = { latitude: Number, longitude: Number }

  locate() {
    this.submitButtonTarget.disabled = true
    this.latitudeTarget.value = ""
    this.longitudeTarget.value = ""

    if (!navigator.geolocation) {
      this.statusTarget.textContent = "Location is not available in this browser."
      return
    }

    this.locationButtonTarget.disabled = true
    this.statusTarget.textContent = "Requesting your location..."

    navigator.geolocation.getCurrentPosition(
      ({ coords }) => this.handlePosition(coords),
      (error) => this.handleLocationError(error),
      { enableHighAccuracy: true, timeout: 10_000 }
    )
  }

  handlePosition(coords) {
    this.locationButtonTarget.disabled = false

    if (!Number.isFinite(coords.latitude) || !Number.isFinite(coords.longitude) ||
        coords.latitude < -90 || coords.latitude > 90 ||
        coords.longitude < -180 || coords.longitude > 180) {
      this.statusTarget.textContent = "Your location could not be determined. Please try again."
      return
    }

    this.latitudeTarget.value = coords.latitude
    this.longitudeTarget.value = coords.longitude

    const distance = this.distanceInMeters(coords.latitude, coords.longitude)
    if (distance <= CHECK_IN_RADIUS_METERS) {
      this.submitButtonTarget.disabled = false
      this.statusTarget.textContent = `You are ${Math.round(distance)} m from this spot. You can check in now.`
    } else {
      this.statusTarget.textContent = `You are ${Math.round(distance)} m from this spot. Move within 200 m to check in.`
    }
  }

  handleLocationError(error) {
    this.locationButtonTarget.disabled = false
    this.statusTarget.textContent = error.code === error.PERMISSION_DENIED
      ? "Location permission was denied. Please allow location access to check in."
      : "Your location could not be determined. Please try again."
  }

  distanceInMeters(latitude, longitude) {
    const toRadians = (degrees) => degrees * Math.PI / 180
    const latitudeDelta = toRadians(latitude - this.latitudeValue)
    const longitudeDelta = toRadians(longitude - this.longitudeValue)
    const startLatitude = toRadians(this.latitudeValue)
    const endLatitude = toRadians(latitude)

    const haversine = Math.sin(latitudeDelta / 2) ** 2 +
      Math.cos(startLatitude) * Math.cos(endLatitude) *
      Math.sin(longitudeDelta / 2) ** 2

    return 2 * EARTH_RADIUS_METERS * Math.atan2(Math.sqrt(haversine), Math.sqrt(1 - haversine))
  }
}
