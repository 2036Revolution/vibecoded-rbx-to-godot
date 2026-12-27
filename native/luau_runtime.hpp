#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

struct lua_State;

namespace godot {
class LuauRuntime : public RefCounted {
    GDCLASS(LuauRuntime, RefCounted)
protected:
    static void _bind_methods();
private:
    lua_State *state = nullptr;
    lua_State *script_state = nullptr;
    int script_thread_ref = 0;
    bool initialize_state();
public:
    LuauRuntime() = default;
    ~LuauRuntime();
    Dictionary execute(const String &source, const String &chunk_name = "=(Godot)");
    void reset();
    bool is_initialized() const;
    String get_runtime_name() const;
};
} // namespace godot
