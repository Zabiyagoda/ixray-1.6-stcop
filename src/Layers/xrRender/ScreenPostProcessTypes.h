#pragma once

enum ScreenPostProcessType
{
	Vignette = 0,
	Aberration,
	Saturation,
	Raindrops,
	GasMask,
	Winter,
	// Reuse the unoccupied SPP glass slot; shaders have six elements.
	ProceduralRaindrops = GasMask,
	// R2 only: Winter is the R4 snow pass, so R2 reuses this slot for the PS1 filter.
	PS1Filter = Winter
};