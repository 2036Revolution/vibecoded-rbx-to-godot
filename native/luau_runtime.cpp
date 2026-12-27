#include "luau_runtime.hpp"

#include <cstdlib>
#include <string>

#include <godot_cpp/core/class_db.hpp>

#include "lua.h"
#include "lualib.h"
#include "luacode.h"

namespace godot {
namespace {
thread_local std::string *active_output = nullptr;

int capture_print(lua_State *state) {
    if (active_output == nullptr) return 0;
    const int argument_count = lua_gettop(state);
    for (int index = 1; index <= argument_count; ++index) {
        if (index > 1) active_output->append("\t");
        size_t length = 0;
        const char *value = luaL_tolstring(state, index, &length);
        if (value != nullptr) active_output->append(value, length);
        lua_pop(state, 1);
    }
    active_output->append("\n");
    return 0;
}

void open_safe_libraries(lua_State *state) {
    luaopen_base(state); lua_pop(state, 1);
    luaopen_coroutine(state); lua_setglobal(state, LUA_COLIBNAME);
    luaopen_table(state); lua_setglobal(state, LUA_TABLIBNAME);
    luaopen_string(state); lua_setglobal(state, LUA_STRLIBNAME);
    luaopen_bit32(state); lua_setglobal(state, LUA_BITLIBNAME);
    luaopen_buffer(state); lua_setglobal(state, LUA_BUFFERLIBNAME);
    luaopen_utf8(state); lua_setglobal(state, LUA_UTF8LIBNAME);
    luaopen_math(state); lua_setglobal(state, LUA_MATHLIBNAME);
}

Dictionary make_result(bool ok, const String &output, const String &error) {
    Dictionary result;
    result["ok"] = ok;
    result["output"] = output;
    result["error"] = error;
    return result;
}

String stack_error(lua_State *state, const String &fallback) {
    size_t length = 0;
    const char *message = lua_tolstring(state, -1, &length);
    return message == nullptr ? fallback : String::utf8(message, static_cast<int>(length));
}
} // namespace

void LuauRuntime::_bind_methods() {
    ClassDB::bind_method(D_METHOD("execute", "source", "chunk_name"), &LuauRuntime::execute, DEFVAL("=(Godot)"));
    ClassDB::bind_method(D_METHOD("get_runtime_name"), &LuauRuntime::get_runtime_name);
    ClassDB::bind_method(D_METHOD("reset"), &LuauRuntime::reset);
    ClassDB::bind_method(D_METHOD("is_initialized"), &LuauRuntime::is_initialized);
}

LuauRuntime::~LuauRuntime() {
    reset();
}

bool LuauRuntime::initialize_state() {
    if (state != nullptr && script_state != nullptr) return true;

    state = luaL_newstate();
    if (state == nullptr) return false;

    open_safe_libraries(state);
    lua_pushcfunction(state, capture_print, "print");
    lua_setglobal(state, "print");

    // Shared libraries and host globals are immutable. Each logical script
    // executes on its own sandbox thread with a persistent writable _G.
    luaL_sandbox(state);
    script_state = lua_newthread(state);
    if (script_state == nullptr) {
        lua_close(state);
        state = nullptr;
        return false;
    }
    luaL_sandboxthread(script_state);
    script_thread_ref = lua_ref(state, -1);
    lua_pop(state, 1);
    return true;
}

Dictionary LuauRuntime::execute(const String &source, const String &chunk_name) {
    if (!initialize_state()) return make_result(false, String(), "Could not create a Luau VM state.");

    CharString source_utf8 = source.utf8();
    CharString chunk_utf8 = chunk_name.utf8();
    std::string captured_output;
    active_output = &captured_output;

    size_t bytecode_size = 0;
    char *bytecode = luau_compile(source_utf8.get_data(), source_utf8.length(), nullptr, &bytecode_size);
    if (bytecode == nullptr || bytecode_size == 0) {
        active_output = nullptr;
        if (bytecode != nullptr) std::free(bytecode);
        return make_result(false, String::utf8(captured_output.c_str()), "Luau compiler returned empty bytecode.");
    }
    if (bytecode[0] == 0) {
        const String error = String::utf8(bytecode + 1);
        std::free(bytecode);
        active_output = nullptr;
        return make_result(false, String::utf8(captured_output.c_str()), error);
    }

    const int load_status = luau_load(script_state, chunk_utf8.get_data(), bytecode, bytecode_size, 0);
    std::free(bytecode);
    if (load_status != 0) {
        const String error = stack_error(script_state, "Unknown Luau bytecode loading error.");
        lua_settop(script_state, 0);
        active_output = nullptr;
        return make_result(false, String::utf8(captured_output.c_str()), error);
    }

    const int call_status = lua_pcall(script_state, 0, 0, 0);
    if (call_status != 0) {
        const String error = stack_error(script_state, "Unknown Luau runtime error.");
        lua_settop(script_state, 0);
        active_output = nullptr;
        return make_result(false, String::utf8(captured_output.c_str()), error);
    }

    lua_settop(script_state, 0);
    active_output = nullptr;
    return make_result(true, String::utf8(captured_output.c_str()), String());
}

void LuauRuntime::reset() {
    if (state != nullptr) lua_close(state);
    state = nullptr;
    script_state = nullptr;
    script_thread_ref = LUA_REFNIL;
}

bool LuauRuntime::is_initialized() const {
    return state != nullptr && script_state != nullptr;
}

String LuauRuntime::get_runtime_name() const { return "Luau"; }
} // namespace godot
