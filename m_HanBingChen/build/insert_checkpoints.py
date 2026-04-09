#!/usr/bin/env python3
"""Insert stderr checkpoint logs into runtime.cc Init() method"""
import sys

path = sys.argv[1]
with open(path, "r") as f:
    content = f.read()

markers = [
    ("  dump_gc_performance_on_shutdown_ = runtime_options", "after_Heap", "after"),
    ("  QuasiAtomic::Startup();", "before_QuasiAtomic", "before"),
    ("  BlockSignals();", "before_BlockSignals", "before"),
    ("  InitPlatformSignalHandlers();", "before_InitPlatSig", "before"),
    ("  fault_manager.Init(", "before_fault_mgr", "before"),
    ("  java_vm_ = JavaVMExt::Create(", "before_JavaVMExt", "before"),
    ("  Thread::Startup();", "before_Thread_Start", "before"),
    ("  Thread* self = Thread::Attach(", "before_Thread_Attach", "before"),
]

count = 0
for marker, label, pos in markers:
    idx = content.find(marker)
    if idx > 0:
        log_line = '  fprintf(stderr, "[CKPT: %s]\\n"); fflush(stderr);\n' % label
        if pos == "before":
            content = content[:idx] + log_line + content[idx:]
        else:
            eol = content.find("\n", idx)
            content = content[:eol+1] + log_line + content[eol+1:]
        count += 1

with open(path, "w") as f:
    f.write(content)
print("Inserted %d checkpoints" % count)
