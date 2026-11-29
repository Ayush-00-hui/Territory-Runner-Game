package geo

import "testing"

func TestDoSegmentsIntersect_SmallSegments3mCrossing(t *testing.T) {
	// Two 3.3-meter segments crossing each other perpendicularly
	// Center at lat 51.50000, lng -0.12000
	// 3 meters in lat is ~0.000027 degrees
	// 3 meters in lng is ~0.000043 degrees at lat 51.5

	p1 := LatLng{Latitude: 51.500000, Longitude: -0.120000}
	p2 := LatLng{Latitude: 51.500030, Longitude: -0.120000} // Vertical 3.3m segment

	p3 := LatLng{Latitude: 51.500015, Longitude: -0.120025} // Horizontal 3.5m segment
	p4 := LatLng{Latitude: 51.500015, Longitude: -0.119975}

	intersects := DoSegmentsIntersect(p1, p2, p3, p4)
	if !intersects {
		t.Fatalf("Expected small 3.3m segments to intersect, but DoSegmentsIntersect returned false due to threshold")
	}
}
