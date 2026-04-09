#pragma once
#include <functional>
#include <string>
#include <cstdint>

namespace android {
namespace procinfo {

struct MapInfo {
    uint64_t start;
    uint64_t end;
    uint16_t flags;
    uint64_t pgoff;
    ino_t inode;
    std::string name;
    bool shared;
};

inline bool ReadMapFile(const std::string&, 
                        const std::function<void(const MapInfo&)>&) { return false; }

inline bool ReadMapFileContent(const char*,
                               const std::function<void(const MapInfo&)>&) { return false; }

inline bool ReadProcessMaps(pid_t, 
                            const std::function<void(const MapInfo&)>&) { return false; }

} // namespace procinfo
} // namespace android
