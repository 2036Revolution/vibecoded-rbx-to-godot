#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

class LuauRuntime : public RefCounted {
    GDCLASS(LuauRuntime, RefCounted)

protected:
    static void _bind_methods();

public:
    LuauRuntime() = default;
    ~LuauRuntime() = default;

    Dictionary execute(const String &source, const String &chunk_name = "=(Godot)");
    String get_runtime_name() const;
};

} // namespace godot
