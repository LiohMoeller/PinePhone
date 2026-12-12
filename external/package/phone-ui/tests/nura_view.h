/* One uniform scale in output pixels. SDL events use window units. */
typedef struct { int x,y,w,h; } PhoneView;
static PhoneView phone_view(int w, int h)
{
	int width = w < h / 2 ? w : h / 2;
	return (PhoneView){(w-width)/2, (h-2*width)/2, width, 2*width};
}
static int phone_point(PhoneView v, int ow, int oh, int ww, int wh, float *x, float *y)
{
	if (ww <= 0 || wh <= 0 || v.w <= 0) return 0;
	float a = (*x * ow / ww - v.x) * WIDTH / v.w;
	float b = (*y * oh / wh - v.y) * HEIGHT / v.h;
	*x = a < 0 ? 0 : a >= WIDTH ? WIDTH-1 : a;
	*y = b < 0 ? 0 : b >= HEIGHT ? HEIGHT-1 : b;
	return a >= 0 && a < WIDTH && b >= 0 && b < HEIGHT;
}
