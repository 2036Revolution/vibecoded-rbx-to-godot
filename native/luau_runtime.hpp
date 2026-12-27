#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

struct lua_State;

namespace godot {
class Object;
class LuauRuntime : public RefCounted {
    GDCLASS(LuauRuntime, RefCounted)
protected:
    static void _bind_methods();
private:
    lua_State *state = nullptr;
    lua_State *script_state = nullptr;
    int script_thread_ref = 0;
    uint64_t data_model_id = 0;
    uint64_t script_instance_id = 0;
    Ref<RefCounted> data_model_ref;
    Ref<RefCounted> script_instance_ref;
    bool initialize_state();
    void install_host_globals();
public:
    LuauRuntime() = default;
    ~LuauRuntime();
    Dictionary execute(const String &source, const String &chunk_name = "=(Godot)");
    void reset();
    bool is_initialized() const;
    String get_runtime_name() const;
    void set_data_model(Object *value);
    void set_script_instance(Object *value);
};
} // namespace godot
