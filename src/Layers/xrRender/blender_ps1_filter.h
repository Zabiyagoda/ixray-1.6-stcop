#pragma once

// PS1 horror look pass. Shared header, implemented per renderer (R1 and R2 use their own blenders).
class CBlender_PS1Filter : public IBlender
{
public:
    virtual const char* getComment() { return "CBlender_PS1Filter"; }
    virtual bool canBeDetailed() { return false; }
    virtual bool canBeLMAPped() { return false; }

    virtual void Compile(CBlender_Compile& C);

    CBlender_PS1Filter();
    virtual ~CBlender_PS1Filter();
};
