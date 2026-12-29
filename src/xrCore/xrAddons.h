#pragma once

#include "xrCore.h"

class CAddonManager final
{
private:
	shared_str currentPlatform;
public:
	struct AddonInfo
	{
		shared_str EntryDir;     // Корень аддона
		shared_str AddonName;    // Уникальное имя
		shared_str ScriptInit;   // init-скрипт (без .script)

		xr_vector<xr_string> Dependencies;
		xr_set<xr_string> Platforms;
	};

public:
	CAddonManager() = default;
	~CAddonManager() = default;

	void Initialize();
	bool CanApply(xr_string& TempPath, CLocatorAPI::file& Desc);

	void MountAddons();

	// Files under <addon>\platforms\<platform>\ mount after the addon root,
	// as if they were in the root; other platforms' subfolders are skipped.
	static constexpr const char* PlatformsDir = "platforms";

	// Plain text file in the addons folder: one addon name per line, '#' starts a comment.
	// Listed addons are not discovered, so their files are never mounted.
	static constexpr const char* DisabledListFile = "disabled.txt";

private:
	void CollectAddons();
	void ReadMetaInfo(const xr_string& InitFile);
	void ReadDisabledList(const xr_string& AddonsRoot);
	bool IsDisabled(const shared_str& AddonName) const;
	void ResolveDependencies();

	bool IsMountingPlatformDir = false;
	xr_vector<xr_string> DisabledAddons;

public:
	xr_vector<AddonInfo> Addons;
};

extern XRCORE_API CAddonManager* GAddonsManager;