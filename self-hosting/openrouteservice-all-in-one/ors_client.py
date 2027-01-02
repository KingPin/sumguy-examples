"""
ORS Python client example — switch between public API and self-hosted with one parameter.
Requires: pip install openrouteservice
"""

import openrouteservice

# --- Self-hosted (no API key needed) ---
client = openrouteservice.Client(
    base_url="http://localhost:8080/ors"
)

# Short drive across San Francisco (a default instance caps routes at 100 km)
route = client.directions(
    coordinates=[[-122.4194, 37.7749], [-122.4089, 37.7853]],
    profile="driving-car",
    format="geojson",
)

props = route["features"][0]["properties"]["summary"]
print(f"Distance: {props['distance'] / 1000:.1f} km")
print(f"Duration: {props['duration'] / 60:.1f} min")

# Isochrone — 15-minute walking zone around downtown SF
iso = client.isochrones(
    locations=[[-122.4194, 37.7749]],
    profile="foot-walking",
    range=[900],      # seconds
    attributes=["area"],
)
print(f"Isochrone area: {iso['features'][0]['properties']['area']:.0f} m²")
