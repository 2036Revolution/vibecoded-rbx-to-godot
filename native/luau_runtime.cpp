#include "luau_runtime.hpp"

#include <cstdlib>
#include <string>
#include <vector>

#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/object.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/callable.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string_name.hpp>

#include "lua.h"
#include "lualib.h"
#include "luacode.h"

namespace godot {
namespace {
thread_local std::string *active_output = nullptr;
constexpr const char *OBJECT_METATABLE = "GodotRobloxInstance";

struct LuaGodotObject { uint64_t object_id; };

Object *get_object(lua_State *L, int index) {
    auto *wrapped = static_cast<LuaGodotObject *>(luaL_checkudata(L, index, OBJECT_METATABLE));
    return wrapped == nullptr ? nullptr : ObjectDB::get_instance(wrapped->object_id);
}

void push_object(lua_State *L, Object *object) {
    if (object == nullptr || object->is_queued_for_deletion()) { lua_pushnil(L); return; }
    auto *wrapped = static_cast<LuaGodotObject *>(lua_newuserdatadtor(L, sizeof(LuaGodotObject), nullptr));
    wrapped->object_id = object->get_instance_id();
    luaL_getmetatable(L, OBJECT_METATABLE);
    lua_setmetatable(L, -2);
}

Variant to_variant(lua_State *L, int index) {
    switch (lua_type(L, index)) {
        case LUA_TNIL: return Variant();
        case LUA_TBOOLEAN: return Variant(lua_toboolean(L, index) != 0);
        case LUA_TNUMBER: return Variant(lua_tonumber(L, index));
        case LUA_TSTRING: {
            size_t length = 0; const char *value = lua_tolstring(L, index, &length);
            return Variant(String::utf8(value, static_cast<int>(length)));
        }
        case LUA_TUSERDATA: {
            Object *object = get_object(L, index);
            return object == nullptr ? Variant() : Variant(object);
        }
        default: return Variant();
    }
}

void push_variant(lua_State *L, const Variant &value) {
    switch (value.get_type()) {
        case Variant::NIL: lua_pushnil(L); break;
        case Variant::BOOL: lua_pushboolean(L, static_cast<bool>(value)); break;
        case Variant::INT: lua_pushinteger(L, static_cast<lua_Integer>(static_cast<int64_t>(value))); break;
        case Variant::FLOAT: lua_pushnumber(L, static_cast<double>(value)); break;
        case Variant::STRING: {
            CharString text = String(value).utf8(); lua_pushlstring(L, text.get_data(), text.length()); break;
        }
        case Variant::OBJECT: push_object(L, value); break;
        case Variant::ARRAY: {
            Array array = value; lua_createtable(L, array.size(), 0);
            for (int i = 0; i < array.size(); ++i) { push_variant(L, array[i]); lua_rawseti(L, -2, i + 1); }
            break;
        }
        case Variant::DICTIONARY: {
            Dictionary dictionary = value; lua_newtable(L);
            Array keys = dictionary.keys();
            for (int i = 0; i < keys.size(); ++i) {
                Variant key = keys[i]; push_variant(L, dictionary[key]); 
                if (key.get_type() == Variant::STRING) { CharString k = String(key).utf8(); lua_setfield(L, -2, k.get_data()); }
                else { lua_pop(L, 1); }
            }
            break;
        }
        default: lua_pushnil(L); break;
    }
}

String lua_string(lua_State *L, int index) {
    size_t length = 0; const char *value = luaL_checklstring(L, index, &length);
    return String::utf8(value, static_cast<int>(length));
}

int invoke_method(lua_State *L) {
    Object *object = get_object(L, 1);
    if (object == nullptr) return luaL_error(L, "attempt to call a method on a destroyed Instance");
    size_t method_length = 0;
    const char *method_data = lua_tolstring(L, lua_upvalueindex(1), &method_length);
    StringName method(String::utf8(method_data, static_cast<int>(method_length)));
    Array args;
    for (int i = 2; i <= lua_gettop(L); ++i) args.append(to_variant(L, i));
    Variant result = object->callv(method, args);
    push_variant(L, result);
    return 1;
}

bool has_property(Object *object, const StringName &name) {
    Array properties = object->get_property_list();
    for (int i = 0; i < properties.size(); ++i) {
        Dictionary property = properties[i];
        if (StringName(property.get("name", String())) == name) return true;
    }
    return false;
}

int object_index(lua_State *L) {
    Object *object = get_object(L, 1);
    if (object == nullptr) { lua_pushnil(L); return 1; }
    String key = lua_string(L, 2);
    if (key == "Name" && has_property(object, StringName("instance_name"))) {
        push_variant(L, object->get("instance_name")); return 1;
    }
    if (key == "ClassName" && has_property(object, StringName("roblox_class_name"))) {
        push_variant(L, object->get("roblox_class_name")); return 1;
    }
    if (key == "Parent" && object->has_method("get_parent_instance")) {
        push_variant(L, object->call("get_parent_instance")); return 1;
    }
    StringName property(key);
    if (has_property(object, property)) { push_variant(L, object->get(property)); return 1; }
    if (object->has_method("get_property")) { push_variant(L, object->call("get_property", key)); return 1; }
    if (object->has_method(property)) {
        lua_pushvalue(L, 2); lua_pushcclosure(L, invoke_method, 1); return 1;
    }
    lua_pushnil(L); return 1;
}

int object_newindex(lua_State *L) {
    Object *object = get_object(L, 1);
    if (object == nullptr) return luaL_error(L, "cannot assign a property on a destroyed Instance");
    String key = lua_string(L, 2);
    Variant value = to_variant(L, 3);
    if (key == "Name") {
        object->set("instance_name", value); return 0;
    }
    if (key == "Parent") {
        Object *parent = value.get_type() == Variant::OBJECT ? static_cast<Object *>(value) : nullptr;
        if (parent != nullptr && !parent->has_method("add_child_instance")) return luaL_error(L, "Parent must be a Roblox Instance");
        if (parent != nullptr) parent->call("add_child_instance", object);
        else if (object->has_method("set_parent")) object->call("set_parent", Variant());
        return 0;
    }
    if (object->has_method("set_property")) {
        object->call("set_property", key, value); return 0;
    }
    if (has_property(object, StringName(key))) { object->set(StringName(key), value); return 0; }
    return luaL_error(L, "unknown Roblox Instance property '%s'", key.utf8().get_data());
}

int object_equal(lua_State *L) {
    auto *left = static_cast<LuaGodotObject *>(luaL_checkudata(L, 1, OBJECT_METATABLE));
    auto *right = static_cast<LuaGodotObject *>(luaL_checkudata(L, 2, OBJECT_METATABLE));
    lua_pushboolean(L, left->object_id == right->object_id);
    return 1;
}

int object_tostring(lua_State *L) {
    Object *object = get_object(L, 1);
    if (object == nullptr) { lua_pushstring(L, "nil"); return 1; }
    String text = object->has_method("GetFullName") ? String(object->call("GetFullName")) : object->get_class();
    CharString utf8 = text.utf8(); lua_pushlstring(L, utf8.get_data(), utf8.length()); return 1;
}

int instance_new(lua_State *L) {
    Object *data_model = nullptr;
    lua_getglobal(L, "game");
    if (lua_type(L, -1) == LUA_TUSERDATA) data_model = get_object(L, -1);
    lua_pop(L, 1);
    if (data_model == nullptr || !data_model->has_method("CreateInstance"))
        return luaL_error(L, "Instance.new requires an attached RobloxDataModel");
    String class_name = lua_string(L, 1);
    String instance_name = lua_gettop(L) >= 2 && lua_type(L, 2) == LUA_TSTRING ? lua_string(L, 2) : class_name;
    Variant created_value = data_model->call("CreateInstance", class_name, instance_name);
    Object *created = created_value.get_type() == Variant::OBJECT ? static_cast<Object *>(created_value) : nullptr;
    push_object(L, created);
    return 1;
}

int capture_print(lua_State *state) {
    if (active_output == nullptr) return 0;
    const int argument_count = lua_gettop(state);
    for (int index = 1; index <= argument_count; ++index) {
        if (index > 1) active_output->append("\\t");
        size_t length = 0; const char *value = luaL_tolstring(state, index, &length);
        if (value != nullptr) active_output->append(value, length);
        lua_pop(state, 1);
    }
    active_output->append("\\n"); return 0;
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

void register_object_metatable(lua_State *L) {
    luaL_newmetatable(L, OBJECT_METATABLE);
    lua_pushcfunction(L, object_index, "__index"); lua_setfield(L, -2, "__index");
    lua_pushcfunction(L, object_newindex, "__newindex"); lua_setfield(L, -2, "__newindex");
    lua_pushcfunction(L, object_tostring, "__tostring"); lua_setfield(L, -2, "__tostring");
    lua_pushcfunction(L, object_equal, "__eq"); lua_setfield(L, -2, "__eq");
    lua_pop(L, 1);
}

Dictionary make_result(bool ok, const String &output, const String &error) {
    Dictionary result; result["ok"] = ok; result["output"] = output; result["error"] = error; return result;
}
String stack_error(lua_State *L, const String &fallback) {
    size_t length = 0; const char *message = lua_tolstring(L, -1, &length);
    return message == nullptr ? fallback : String::utf8(message, static_cast<int>(length));
}
} // namespace

void LuauRuntime::_bind_methods() {
    ClassDB::bind_method(D_METHOD("execute", "source", "chunk_name"), &LuauRuntime::execute, DEFVAL("=(Godot)"));
    ClassDB::bind_method(D_METHOD("get_runtime_name"), &LuauRuntime::get_runtime_name);
    ClassDB::bind_method(D_METHOD("reset"), &LuauRuntime::reset);
    ClassDB::bind_method(D_METHOD("is_initialized"), &LuauRuntime::is_initialized);
    ClassDB::bind_method(D_METHOD("set_data_model", "data_model"), &LuauRuntime::set_data_model);
    ClassDB::bind_method(D_METHOD("set_script_instance", "script_instance"), &LuauRuntime::set_script_instance);
}

LuauRuntime::~LuauRuntime() { reset(); }

void LuauRuntime::set_data_model(Object *value) {
    data_model_id = value == nullptr ? 0 : value->get_instance_id();
    data_model_ref = Ref<RefCounted>(Object::cast_to<RefCounted>(value));
    if (state != nullptr) install_host_globals();
}
void LuauRuntime::set_script_instance(Object *value) {
    script_instance_id = value == nullptr ? 0 : value->get_instance_id();
    script_instance_ref = Ref<RefCounted>(Object::cast_to<RefCounted>(value));
    if (state != nullptr) install_host_globals();
}

void LuauRuntime::install_host_globals() {
    if (script_state == nullptr) return;
    register_object_metatable(script_state);
    Object *data_model = data_model_id == 0 ? nullptr : ObjectDB::get_instance(data_model_id);
    if (data_model != nullptr) {
        push_object(script_state, data_model); lua_setglobal(script_state, "game");
        if (data_model->has_method("get_workspace")) {
            Variant workspace = data_model->call("get_workspace");
            push_variant(script_state, workspace); lua_setglobal(script_state, "workspace");
        }
    } else {
        lua_pushnil(script_state); lua_setglobal(script_state, "game");
        lua_pushnil(script_state); lua_setglobal(script_state, "workspace");
    }
    Object *script = script_instance_id == 0 ? nullptr : ObjectDB::get_instance(script_instance_id);
    push_object(script_state, script); lua_setglobal(script_state, "script");

    lua_newtable(script_state);
    lua_pushcfunction(script_state, instance_new, "Instance.new");
    lua_setfield(script_state, -2, "new");
    lua_setglobal(script_state, "Instance");
}

bool LuauRuntime::initialize_state() {
    if (state != nullptr && script_state != nullptr) return true;
    state = luaL_newstate();
    if (state == nullptr) return false;
    open_safe_libraries(state);
    lua_pushcfunction(state, capture_print, "print"); lua_setglobal(state, "print");
    luaL_sandbox(state);
    script_state = lua_newthread(state);
    if (script_state == nullptr) { lua_close(state); state = nullptr; return false; }
    luaL_sandboxthread(script_state);
    script_thread_ref = lua_ref(state, -1);
    lua_pop(state, 1);
    install_host_globals();
    return true;
}

Dictionary LuauRuntime::execute(const String &source, const String &chunk_name) {
    if (!initialize_state()) return make_result(false, String(), "Could not create a Luau VM state.");
    CharString source_utf8 = source.utf8(); CharString chunk_utf8 = chunk_name.utf8();
    std::string captured_output; active_output = &captured_output;
    size_t bytecode_size = 0;
    char *bytecode = luau_compile(source_utf8.get_data(), source_utf8.length(), nullptr, &bytecode_size);
    if (bytecode == nullptr || bytecode_size == 0) {
        active_output = nullptr; if (bytecode != nullptr) std::free(bytecode);
        return make_result(false, String(), "Luau compiler returned empty bytecode.");
    }
    if (bytecode[0] == 0) {
        String error = String::utf8(bytecode + 1); std::free(bytecode); active_output = nullptr;
        return make_result(false, String(), error);
    }
    int load_status = luau_load(script_state, chunk_utf8.get_data(), bytecode, bytecode_size, 0);
    std::free(bytecode);
    if (load_status != 0) {
        String error = stack_error(script_state, "Unknown Luau bytecode loading error.");
        lua_settop(script_state, 0); active_output = nullptr; return make_result(false, String(), error);
    }
    int call_status = lua_pcall(script_state, 0, 0, 0);
    if (call_status != 0) {
        String error = stack_error(script_state, "Unknown Luau runtime error.");
        lua_settop(script_state, 0); active_output = nullptr;
        return make_result(false, String::utf8(captured_output.c_str()), error);
    }
    lua_settop(script_state, 0); active_output = nullptr;
    return make_result(true, String::utf8(captured_output.c_str()), String());
}

void LuauRuntime::reset() {
    if (state != nullptr) lua_close(state);
    state = nullptr; script_state = nullptr; script_thread_ref = LUA_REFNIL;
}
bool LuauRuntime::is_initialized() const { return state != nullptr && script_state != nullptr; }
String LuauRuntime::get_runtime_name() const { return "Luau"; }
} // namespace godot
