#include "stdafx.h"
#include "../xrRender/blender_ps1_filter.h"

CBlender_PS1Filter::CBlender_PS1Filter() { description.CLS = 0; }
CBlender_PS1Filter::~CBlender_PS1Filter() = default;

// Element 0 reads the frame from $user$rendertarget, element 1 reads the temp target.
// The same ping-pong layout as FXAA: frame -> temp (element 0), temp -> frame (element 1).
void CBlender_PS1Filter::Compile(CBlender_Compile& C)
{
    IBlender::Compile(C);

    switch (C.iElement)
    {
    case 0:
        C.r_Pass("fxaa_main", "ps1_filter", false, false, false);
        C.r_Sampler("s_image", "$user$rendertarget");
        C.r_End();
        break;
    case 1:
        C.r_Pass("fxaa_main", "ps1_filter", false, false, false);
        C.r_Sampler("s_image", "$user$rendertarget_temp");
        C.r_End();
        break;
    }
}
