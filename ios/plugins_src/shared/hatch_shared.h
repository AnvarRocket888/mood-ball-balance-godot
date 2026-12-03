// hatch_shared.h
// Общие утилиты нативных iOS-плагинов кора: GDCLASS-хелперы, строки, события,
// работа с главным потоком. Используется всеми плагинами (Hatch*).

#pragma once

#include "core/config/engine.h"
#include "core/object/class_db.h"
#include "core/object/object.h"
#include "core/string/ustring.h"

#include <functional>
#include <mutex>
#include <string>
#include <vector>

namespace hatch {

// ── Строки ────────────────────────────────────────────────────────────────────

inline std::string to_std(const String &value) {
	return std::string(value.utf8().get_data());
}

inline String to_godot(const std::string &value) {
	return String(value.c_str());
}

inline std::string json_escape(const std::string &value) {
	std::string out;
	out.reserve(value.size() + 8);
	for (char character : value) {
		switch (character) {
			case '"': out += "\\\""; break;
			case '\\': out += "\\\\"; break;
			case '\n': out += "\\n"; break;
			case '\r': out += "\\r"; break;
			case '\t': out += "\\t"; break;
			default:
				if (static_cast<unsigned char>(character) < 0x20) {
					char buffer[8];
					snprintf(buffer, sizeof(buffer), "\\u%04x", character);
					out += buffer;
				} else {
					out += character;
				}
		}
	}
	return out;
}

// ── Поток ─────────────────────────────────────────────────────────────────────

bool is_main_thread();

void run_on_main(std::function<void()> task);

// ── Очередь событий для GDScript (pull-модель) ────────────────────────────────
// Нативные колбэки кладут события в очередь, GDScript забирает их вызовом
// take_events() и раздаёт по сервисам кора. Так не нужны нативные сигналы
// (их ABI в шаблонах не экспортируется).

class EventQueue {
public:
	void push_json(const std::string &event_json) {
		std::lock_guard<std::mutex> lock(mutex);
		events.push_back(event_json);
	}

	std::string take_json_array() {
		std::lock_guard<std::mutex> lock(mutex);
		std::string out = "[";
		for (size_t index = 0; index < events.size(); ++index) {
			if (index > 0) {
				out += ",";
			}
			out += events[index];
		}
		out += "]";
		events.clear();
		return out;
	}

private:
	std::mutex mutex;
	std::vector<std::string> events;
};

// Универсальный JSON-объект события: поля через пары ключ-значение.
inline std::string make_event(const std::string &type, const std::vector<std::pair<std::string, std::string>> &fields) {
	std::string out = "{\"type\":\"" + json_escape(type) + "\"";
	for (const auto &field : fields) {
		out += ",\"" + json_escape(field.first) + "\":\"" + json_escape(field.second) + "\"";
	}
	out += "}";
	return out;
}

} // namespace hatch

// ── Макросы для плагинов ──────────────────────────────────────────────────────

// Объявляет класс-плагин с GDCLASS.
#define HATCH_PLUGIN_CLASS(m_class_name)         \
	class m_class_name : public Object {         \
		GDCLASS(m_class_name, Object);

#define HATCH_PLUGIN_CLASS_END() };

// Регистрирует engine-синглтон.
#define HATCH_REGISTER_SINGLETON(m_class_name, m_singleton_name, m_pointer)                    \
	{                                                                                          \
		m_pointer = memnew(m_class_name);                                                      \
		Engine::get_singleton()->add_singleton(                                                \
				Engine::Singleton(m_singleton_name, static_cast<Object *>(m_pointer)));        \
	}

#define HATCH_UNREGISTER_SINGLETON(m_pointer) \
	{                                         \
		if (m_pointer) {                      \
			memdelete(m_pointer);             \
			m_pointer = nullptr;              \
		}                                     \
	}
