// Slow fades into black show steps on an 8-bit screen. A little fixed grain hides them.
float grain(vec2 pixel) {
	return (fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
}
