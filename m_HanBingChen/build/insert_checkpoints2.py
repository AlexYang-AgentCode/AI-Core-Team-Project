#!/usr/bin/env python3
"""Add more checkpoints after Thread::Attach in runtime.cc"""
import sys

path = sys.argv[1]
with open(path, "r") as f:
    content = f.read()

# Additional checkpoints after Thread::Attach
markers = [
    ("  self->TransitionFromSuspendedToRunnable()", "Transition_Runnable", "before"),
    ("  GetHeap()->EnableObjectValidation()", "EnableObjValidation", "before"),
    ("  CHECK_GE(GetHeap()->GetContinuousSpaces()", "CHECK_ContinuousSpaces", "before"),
    ("    class_linker_ = new ClassLinker(", "new_ClassLinker", "before"),
    ("      OpenBootDexFiles(ArrayRef<const std::string>(GetBootClassPath()),", "OpenBootDexFiles", "before"),
    ("    if (!class_linker_->InitWithoutImage(", "InitWithoutImage", "before"),
]

count = 0
for marker, label, pos in markers:
    idx = content.find(marker)
    if idx > 0 and ("CKPT: %s" % label) not in content:
        log_line = '    fprintf(stderr, "[CKPT: %s]\\n"); fflush(stderr);\n' % label
        if pos == "before":
            content = content[:idx] + log_line + content[idx:]
        count += 1

with open(path, "w") as f:
    f.write(content)
print("Inserted %d additional checkpoints" % count)
