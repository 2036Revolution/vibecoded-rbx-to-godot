#include "luau_runtime.hpp"

#include <cstdlib>
#include <string>

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include "lua.h"
#include "lualib.h"
#include "luacode.h"

namespace godot {
namespace {

thread_local std::string *active_output = nullptr;

int capture_print(lua_State *state) {
    if (active_output == nullptr) {
        return 0;
    }

    const int argument_count = lua_gettop(state);
    for (int index = 1; index <= argument_count; ++index) {
        if (index > 1) {
            active_output->append("\t");
        }

        size_t length = 0;
        const char *value = luaL_tolstring(state, index, &length);
        if (value != nullptr) {
            active_output->append(value, length);
        }
        lua_pop(state, 1);
    }

    active_output->append("\n");
    return 0;
}

void open_safe_libraries(lua_State *state) {
    // Deliberately omit the os and debug libraries. No Godot or host APIs
    // are exposed to scripts by this first proof of concept.
    luaopen_base(state);
    lua_pop(state, 1);

    luaopen_coroutine(state);
    lua_setglobal(state, LUA_COLIBNAME);

    luaopen_table(state);
    lua_setglobal(state, LUA_TABLIBNAME);

    luaopen_string(state);
    lua_setglobal(state, LUA_STRLIBNAME);

    luaopen_bit32(state);
    lua_setglobal(state, LUA_BITLIBNAME);

    luaopen_buffer(state);
    lua_setglobal(state, LUA_BUFFERLIBNAME);

    luaopen_utf8(state);
    lua_setglobal(state, LUA_UTF8LIBNAME);

    luaopen_math(state);
    lua_setglobal(state, LUA_MATHLIBNAME);
}

Dictionary make_result(bool ok, const String &output, const String &error) {
    Dictionary result;
    result["ok"] = ok;
    result["output"] = output;
    result["error"] = error;
    return result;
}

} // namespace

void LuauRuntime::_bind_methods() {
    ClassDB::bind_method(
        D_METHOD("execute", "source", "chunk_name"),
        &LuauRuntime::execute,
        DEFVAL("=(Godot)")
    );
    ClassDB::bind_method(D_METHOD("get_runtime_name"), &LuauRuntime::get_runtime_name);
}

Dictionary LuauRuntime::execute(const String &source, const String &chunk_name) {
    CharString source_utf8 = source.utf8();
    CharString chunk_utf8 = chunk_name.utf8();

    lua_State *state = luaL_newstate();
    if (state == nullptr) {
        return make_result(false, String(), "Could not create a Luau VM state.");
    }

    open_safe_libraries(state);

    std::string captured_output;
    active_output = &captured_output;
    lua_pushcfunction(state, capture_print, "print");
    lua_setglobal(state, "print");

    // Freeze the builtin environment only after installing the host print hook.
    luaL_sandbox(state);

    // The sandboxed globals are read-only. A script gets its own writable
    // global table on top, or a plain `score = 1` would be an error.
    lua_State *script = lua_newthread(state);
    luaL_sandboxthread(script);

    size_t bytecode_size = 0;
    char *bytecode = luau_compile(
        source_utf8.get_data(),
        source_utf8.length(),
        nullptr,
        &bytecode_size
    );

    if (bytecode == nullptr || bytecode_size == 0) {
        active_output = nullptr;
        if (bytecode != nullptr) {
            std::free(bytecode);
        }
        lua_close(state);
        return make_result(false, String::utf8(captured_output.c_str()), "Luau compiler returned empty bytecode.");
    }

    // Luau compiler errors are returned as a zero byte followed by a message.
    if (bytecode[0] == 0) {
        const String compiler_error = String::utf8(bytecode + 1);
        std::free(bytecode);
        active_output = nullptr;
        lua_close(state);
        return make_result(false, String::utf8(captured_output.c_str()), compiler_error);
    }

    const int load_status = luau_load(
        script,
        chunk_utf8.get_data(),
        bytecode,
        bytecode_size,
        0
    );
    std::free(bytecode);

    if (load_status != 0) {
        size_t error_length = 0;
        const char *error_text = lua_tolstring(script, -1, &error_length);
        const String error = error_text != nullptr
            ? String::utf8(error_text, static_cast<int>(error_length))
            : String("Unknown Luau bytecode loading error.");

        active_output = nullptr;
        lua_close(state);
        return make_result(false, String::utf8(captured_output.c_str()), error);
    }

    const int call_status = lua_pcall(script, 0, 0, 0);
    if (call_status != 0) {
        size_t error_length = 0;
        const char *error_text = lua_tolstring(script, -1, &error_length);
        const String error = error_text != nullptr
            ? String::utf8(error_text, static_cast<int>(error_length))
            : String("Unknown Luau runtime error.");

        active_output = nullptr;
        lua_close(state);
        return make_result(false, String::utf8(captured_output.c_str()), error);
    }

    active_output = nullptr;
    lua_close(state);
    return make_result(true, String::utf8(captured_output.c_str()), String());
}

String LuauRuntime::get_runtime_name() const {
    return "Luau";
}

} // namespace godot
