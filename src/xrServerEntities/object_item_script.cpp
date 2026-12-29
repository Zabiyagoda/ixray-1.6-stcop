////////////////////////////////////////////////////////////////////////////
//	Module 		: object_item_script.cpp
//	Created 	: 27.05.2004
//  Modified 	: 30.06.2004
//	Author		: Dmitriy Iassenev
//	Description : Object item script class
////////////////////////////////////////////////////////////////////////////

#include "StdAfx.h"
#include "pch_script.h"
#include "object_item_script.h"
#include "object_factory.h"
#include "ai_space.h"
#include "../xrScripts/script_engine.h"

#ifndef NO_XR_GAME
#	include "attachable_item.h"

ObjectFactory::CLIENT_BASE_CLASS *CObjectItemScript::client_object	() const
{
	ObjectFactory::CLIENT_SCRIPT_BASE_CLASS	*object;
	try {
		object	= luabind::object_cast<ObjectFactory::CLIENT_SCRIPT_BASE_CLASS*>(m_client_creator(),luabind::adopt<0>());
	}
	catch(const std::exception& e) {
		Msg		("! Cannot create client object of script class [%s]: %s", script_clsid().c_str(), e.what());
		return	(0);
	}
	catch(const char* error_message) {
		Msg		("! Cannot create client object of script class [%s]: %s", script_clsid().c_str(), error_message ? error_message : "(empty message)");
		return	(0);
	}
	catch(...) {
		// luabind errors carry no C++ message; the Lua error object is usually left on top of the stack.
		lua_State* L = ai().script_engine().lua();
		Msg		("! Cannot create client object of script class [%s]: %s", script_clsid().c_str(), lua_isstring(L, -1) ? lua_tostring(L, -1) : "(no error message)");
		return	(0);
	}
	R_ASSERT	(object);
	return		(object->_construct());
}

#endif

ObjectFactory::SERVER_BASE_CLASS *CObjectItemScript::server_object	(const char* section) const
{
	typedef ObjectFactory::SERVER_SCRIPT_BASE_CLASS		SERVER_SCRIPT_BASE_CLASS;
	typedef ObjectFactory::SERVER_BASE_CLASS			SERVER_BASE_CLASS;
	SERVER_SCRIPT_BASE_CLASS	*object;

	try {
		luabind::object	*instance = 0;
		try {
			instance	= new luabind::object((luabind::object)(m_server_creator(section)));
		}
		catch(const std::exception& e) {
			Msg			("Exception [%s] raised while creating server object from section [%s]", e.what(),section);
			return		(0);
		}
		catch(...) {
			Msg			("Exception raised while creating server object from section [%s]",section);
			return		(0);
		}
		object			= luabind::object_cast<ObjectFactory::SERVER_SCRIPT_BASE_CLASS*>(*instance,luabind::adopt<0>());
		xr_delete		(instance);
	}
	catch(const std::exception& e) {
		Msg				("Exception [%s] raised while casting and adopting script server object from section [%s]", e.what(),section);
		return			(0);
	}
	catch(...) {
		Msg				("Exception raised while creating script server object from section [%s]", section);
		return			(0);
	}

	R_ASSERT			(object);
	SERVER_BASE_CLASS	*o = object->init();
	R_ASSERT			(o);
	return				(o);
}

CObjectItemScript::CObjectItemScript	(
#ifndef NO_XR_GAME
	luabind::object		client_creator, 
#endif
	luabind::object		server_creator, 
	const CLASS_ID		&clsid, 
	const char*				script_clsid
) : 
	inherited								(clsid,script_clsid)
{
#ifndef NO_XR_GAME
	m_client_creator						= client_creator;
#endif
	m_server_creator						= server_creator;
}

#ifndef NO_XR_GAME

CObjectItemScript::CObjectItemScript	(
	luabind::object		unknown_creator, 
	const CLASS_ID		&clsid, 
	const char*				script_clsid
) : 
	inherited								(clsid,script_clsid)
{
	m_client_creator = m_server_creator		= unknown_creator;
}

#endif
