#!/bin/sh
# Run as the desktop user in a Plasma Mobile terminal. No device access.
set -eu
if [ "$(id -u)" = 0 ]; then echo "Bitte ohne Root starten."; exit 1; fi
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    echo "Kein WAYLAND_DISPLAY. Bitte im Terminal von Plasma Mobile starten."
    exit 1
fi
if ! command -v cc >/dev/null || ! pkg-config --exists 'sdl3 >= 3.2'; then
    echo "Benötigt build-base, pkgconf und sdl3-dev."
    exit 1
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/check.c" <<'EOF'
#include <SDL3/SDL.h>
#include <stdio.h>
enum { W=720, H=1440, SIDE=128, PAD=24 };
static int target(float x,float y) {
    for(int i=0;i<4;i++){
        int a=(i&1)?W-PAD-SIDE:PAD, b=(i&2)?H-PAD-SIDE:PAD;
        if(x>=a && x<a+SIDE && y>=b && y<b+SIDE) return i;
    }
    return -1;
}
#ifdef TEST
#include <assert.h>
int main(void){
    assert(target(24,24)==0 && target(695,24)==1);
    assert(target(24,1415)==2 && target(695,1415)==3);
    assert(target(696,1415)==-1 && target(360,720)==-1);
}
#else
int main(void){
    SDL_SetHint(SDL_HINT_TOUCH_MOUSE_EVENTS,"1");
    if(!SDL_Init(SDL_INIT_VIDEO)) goto fail;
    SDL_Window *win=SDL_CreateWindow("Nura SDL3",360,720,SDL_WINDOW_FULLSCREEN);
    SDL_Renderer *r=win?SDL_CreateRenderer(win,NULL):NULL;
    if(!r || !SDL_SetRenderLogicalPresentation(r,W,H,SDL_LOGICAL_PRESENTATION_LETTERBOX)) goto fail;
    int w=0,h=0,mask=0;
    SDL_GetWindowSizeInPixels(win,&w,&h);
    printf("%s %dx%d renderer=%s\n",SDL_GetCurrentVideoDriver(),w,h,SDL_GetRendererName(r));
    Uint64 end=SDL_GetTicks()+60000;
    while(SDL_GetTicks()<end){
        SDL_Event e;
        while(SDL_PollEvent(&e)){
            if(e.type==SDL_EVENT_QUIT || (e.type==SDL_EVENT_KEY_DOWN && e.key.key==SDLK_ESCAPE)) goto done;
            if(e.type!=SDL_EVENT_MOUSE_BUTTON_DOWN) continue;
            if(!SDL_ConvertEventToRenderCoordinates(r,&e)) goto fail;
            float x=e.button.x,y=e.button.y;
            if(x>=240 && x<480 && y>=650 && y<790) goto done;
            int t=target(x,y);
            if(t>=0) mask|=1<<t;
            printf("%s %.0f %.0f mask=%d\n",e.button.which==SDL_TOUCH_MOUSEID?"touch":"mouse",x,y,mask);
        }
        SDL_SetRenderDrawColor(r,13,31,51,255);
        SDL_RenderClear(r);
        for(int i=0;i<4;i++){
            SDL_FRect box={(i&1)?W-PAD-SIDE:PAD,(i&2)?H-PAD-SIDE:PAD,SIDE,SIDE};
            if(mask&(1<<i)) SDL_SetRenderDrawColor(r,40,205,130,255);
            else SDL_SetRenderDrawColor(r,250,176,50,255);
            SDL_RenderFillRect(r,&box);
        }
        SDL_SetRenderDrawColor(r,192,54,73,255);
        SDL_RenderFillRect(r,&(SDL_FRect){240,650,240,140});
        SDL_SetRenderDrawColor(r,255,255,255,255);
        SDL_SetRenderScale(r,4,4);
        SDL_RenderDebugText(r,74,176,"EXIT");
        SDL_SetRenderScale(r,1,1);
        if(!SDL_RenderPresent(r)) goto fail;
        SDL_Delay(30);
    }
done:
    printf("Eckentest: %s (mask=%d/15)\n",mask==15?"OK":"unvollstaendig",mask);
    SDL_DestroyRenderer(r);
    SDL_DestroyWindow(win);
    SDL_Quit();
    return mask==15?0:2;
fail:
    fprintf(stderr,"SDL: %s\n",SDL_GetError());
    SDL_Quit();
    return 1;
}
#endif
EOF
cc -std=c11 -Wall -Wextra "$tmp/check.c" -o "$tmp/check" $(pkg-config --cflags --libs sdl3)
SDL_VIDEO_DRIVER=wayland "$tmp/check"
