#!/usr/bin/env python3
"""Add stderr checkpoint logs to runtime.cc after Heap() exiting"""
import sys

path = sys.argv[1] if len(sys.argv) > 1 else "/home/HanBingChen/aosp/art/runtime/runtime.cc"
with open(path, "r") as f:
    lines = f.readlines()

checkpoints = [
    ("dump_gc_performance_on_shutdown_", "CKPT: after_Heap"),
    ("QuasiAtomic::Startup()", "CKPT: before_QuasiAtomic"),
    ("BlockSignals()", "CKPT: before_BlockSignals"),
    ("InitPlatformSignalHandlers()", "CKPT: before_InitPlatformSignalHandlers"),
    ("fault_manager.Init", "CKPT: before_fault_manager"),
    ("java_vm_ = JavaVMExt::Create", "CKPT: before_JavaVMExt_Create"),
    ("Thread::Startup()", "CKPT: before_Thread_Startup"),
    ("Thread* self = Thread::Attach", "CKPT: before_Thread_Attach"),
    ("class_linker_ = new ClassLinker", "CKPT: before_ClassLinker"),
    ("class_linker_->InitWithoutImage", "CKPT: before_InitWithoutImage"),
]

inserted = 0
for marker, label in checkpoints:
    for i, line in enumerate(lines):
        if marker in line and "CKPT" not in line:
            indent = len(line) - len(line.lstrip())
            log_line = " " * indent + 'fprintf(stderr, "[%s]\\n"); fflush(stderr);\n' % label
            lines.insert(i, log_line)
            inserted += 1
            break

with open(path, "w") as f:
    f.writelines(lines)

print(f"Inserted {inserted} checkpoints")
