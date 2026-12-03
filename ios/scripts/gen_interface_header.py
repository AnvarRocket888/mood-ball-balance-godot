#!/usr/bin/env python3
"""Генератор core/extension/gdextension_interface.gen.h из gdextension_interface.json.

Нужен, чтобы собирать свои iOS-плагины против C++ ABI движка (путь официальных
godot-ios-plugins): плагины включают заголовки движка (Object/Engine/ClassDB),
а те, в свою очередь, — этот сгенерированный файл. В релизных архивах исходников
Godot его нет (генерируется SCons), поэтому здесь воспроизведён тот же формат.

Использование:
    python3 ios/scripts/gen_interface_header.py <gdextension_interface.json> <out.h>
"""

import json
import sys
from collections import OrderedDict


def snake_to_pascal(name: str) -> str:
    return "".join(part[:1].upper() + part[1:] for part in name.split("_"))


def format_type_and_name(type_name: str, name: str) -> str:
    # "void*" -> "void *name"; "GDExtensionFoo*" -> "GDExtensionFoo *name".
    if type_name.endswith("*"):
        return f"{type_name[:-1].rstrip()} *{name}"
    return f"{type_name} {name}"


def emit_enum(out, enum):
    out.append("typedef enum {")
    for value in enum["values"]:
        out.append(f"\t{value['name']} = {value['value']},")
    out.append(f"}} {enum['name']};")
    out.append("")


def emit_handle(out, handle):
    out.append(f"typedef void *{handle['name']};")
    out.append("")


def emit_alias(out, alias):
    out.append(f"typedef {alias['type']} {alias['name']};")
    out.append("")


def emit_function(out, func, prefix=""):
    args = []
    if func.get("arguments"):
        for arg in func["arguments"]:
            if "name" in arg:
                args.append(format_type_and_name(arg["type"], arg["name"]))
            else:
                args.append(arg["type"])
    if not args:
        args.append("void")
    ret = func["return_value"]["type"] if func.get("return_value") else "void"
    out.append(f"typedef {ret} (*{prefix}{func['name']})({', '.join(args)});")
    out.append("")


def emit_struct(out, struct):
    out.append("typedef struct {")
    for member in struct["members"]:
        out.append(f"\t{format_type_and_name(member['type'], member['name'])};")
    out.append(f"}} {struct['name']};")
    out.append("")



def builtin_types():
    return {
        "void", "int8_t", "uint8_t", "int16_t", "uint16_t", "int32_t", "uint32_t",
        "int64_t", "uint64_t", "size_t", "char", "char16_t", "char32_t", "wchar_t",
        "float", "double", "GDExtensionBool", "GDExtensionInt",
        "GDExtensionInterfaceFunctionPtr", "void_ptr",
    }


def referenced_types(type_info):
    refs = set()
    kind = type_info.get("kind")
    if kind == "alias":
        refs.add(type_info["type"])
    elif kind == "function":
        if type_info.get("return_value"):
            refs.add(type_info["return_value"]["type"])
        for arg in type_info.get("arguments", []):
            refs.add(arg["type"])
    elif kind == "struct":
        for member in type_info["members"]:
            refs.add(member["type"])
    return {ref.rstrip("*").strip() for ref in refs}


def topo_sort_types(types):
    known = {t["name"]: t for t in types}
    builtin = builtin_types()
    ordered = []
    visited = {}

    def visit(name, stack):
        if name in visited:
            return
        if name in stack:
            return
        type_info = known.get(name)
        if type_info is None:
            return
        stack.add(name)
        for ref in referenced_types(type_info):
            if ref in builtin or ref in stack:
                continue
            visit(ref, stack)
        stack.discard(name)
        visited[name] = True
        ordered.append(type_info)

    for type_info in types:
        visit(type_info["name"], set())
    return ordered


def main():
    source_path, out_path = sys.argv[1], sys.argv[2]
    with open(source_path) as handle:
        data = json.load(handle, object_pairs_hook=OrderedDict)

    out = []
    out.append("/* Сгенерировано ios/scripts/gen_interface_header.py из gdextension_interface.json. */")
    out.append("#pragma once")
    out.append("")
    out.append("#ifndef __cplusplus")
    out.append("#include <stddef.h>")
    out.append("#include <stdint.h>")
    out.append("")
    out.append("typedef uint32_t char32_t;")
    out.append("typedef uint16_t char16_t;")
    out.append("#else")
    out.append("#include <cstddef>")
    out.append("#include <cstdint>")
    out.append("")
    out.append('extern "C" {')
    out.append("#endif")
    out.append("")
    out.append("typedef void (*GDExtensionInterfaceFunctionPtr)();")
    out.append("")

    types = data["types"]
    ordered = topo_sort_types(types)
    for type_info in ordered:
        kind = type_info.get("kind")
        if kind == "handle":
            emit_handle(out, type_info)
        elif kind == "alias":
            emit_alias(out, type_info)
        elif kind == "enum":
            emit_enum(out, type_info)
        elif kind == "function":
            emit_function(out, type_info)
        elif kind == "struct":
            emit_struct(out, type_info)

    interface = data.get("interface", [])
    for entry in interface:
        emit_function(out, entry, prefix="GDExtensionInterface")

    out.append("")
    out.append("#ifndef __cplusplus")
    out.append("}")
    out.append("#else")
    out.append("}")
    out.append("#endif")
    out.append("")

    with open(out_path, "w") as handle:
        handle.write("\n".join(out))
    print(f"written: {out_path} ({len(out)} lines)")


if __name__ == "__main__":
    main()
