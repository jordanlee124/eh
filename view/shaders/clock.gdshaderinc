// The clock wraps every two hours, because a graphics card loses its place in very large numbers.
// Speeds are rounded so that everything is exactly where it started when it does.
const float CLOCK_WRAP = 7200.0;
float whole_turns(float speed) {
	return max(1.0, round(speed * CLOCK_WRAP / 6.2831853)) * 6.2831853 / CLOCK_WRAP;
}
