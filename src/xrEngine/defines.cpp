#include "stdafx.h"

#ifdef DEBUG_DRAW
ECORE_API bool bDebug = false;
#endif

// Video
u32 psCurrentBPP = 32;
Flags32 psGameFlags = { rsActorShadow };

// HUD look
bool g_hud_tint_active = false;
float ps_hud_brightness = 0.6f;
float ps_hud_desat = 0.4f;

// textures 
int psTextureLOD = 0;
