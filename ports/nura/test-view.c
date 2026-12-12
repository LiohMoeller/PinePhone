#include <assert.h>
#define WIDTH 720
#define HEIGHT 1440
#include "../../external/package/phone-ui/tests/nura_view.h"

int main(void)
{
	for (int h=1800; h<=2280; h++) {
		PhoneView v=phone_view(1080,h);
		assert(v.w*2==v.h && v.w<=1080 && v.h<=h);
		assert(v.x*2+v.w>=1079 && v.y*2+v.h>=h-1);
		for (int i=0; i<4; i++) {
			float x=(v.x+(90+180*i)*v.w/720.f)/3;
			float y=(v.y+1350*v.h/1440.f)*720/h;
			assert(phone_point(v,1080,h,360,720,&x,&y));
			assert(x>89+180*i && x<91+180*i && y>1349 && y<1351);
		}
		if (v.x>0 || v.y>0) {
			float x=0,y=0;
			assert(!phone_point(v,1080,h,360,720,&x,&y));
		}
	}
}
