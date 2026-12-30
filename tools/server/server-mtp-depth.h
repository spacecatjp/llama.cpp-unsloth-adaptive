#pragma once

#include <cstddef>
#include <cstdint>
#include <string>
#include <string_view>

// Per-slot, incremental classifier. Only inspect committed output, never draft candidates.
// Markdown fences take precedence. For unfenced code, recognize common source-line
// prefixes; ordinary prose stays shallow regardless of its language.
struct server_mtp_depth {
    size_t seen = 0;
    size_t line_start = 0;
    size_t fence_len = 0;
    char fence = 0;
    bool raw = false;
    bool code = false;
    bool reported = false;

    static bool source(std::string_view line) {
        if (line.empty()) return false;
        // Avoid scanning an entire long paragraph on every token.
        std::string s(line.substr(0, 96));
        for (char & c : s) {
            if (c >= 'A' && c <= 'Z') c += 'a' - 'A';
        }
        for (const char * lead : {
            "#!", "#include ", "#include<", "#pragma ", "using namespace ", "int main(",
            "int main (", "public static ", "public class ", "package main", "func main(",
            "def ", "async def ", "fn ", "pub fn ", "use std::", "console.log(",
            "function ", "async function ", "export default ", "<?php", "<!doctype html",
            "<html", "print(", "std::", "printf(", "println!(", "/*", "// ",
            "-- ", "select * ", "create table ", "create index ", "insert into ", "drop table "
        }) {
            if (s.compare(0, std::char_traits<char>::length(lead), lead) == 0) return true;
        }
        auto starts = [&](const char * p) { return s.find(p) == 0; };
        if (starts("from ") && s.find(" import ") != std::string::npos) return true;
        if (starts("import ") && s.find(' ', 7) == std::string::npos) return true;
        if (starts("select ") && (s.find(" from ") != std::string::npos || s.back() == ',')) return true;
        if (starts("with ") && s.find(" as (") != std::string::npos) return true;
        if ((starts("const ") || starts("let ") || starts("var ") || starts("auto ")) &&
            s.find('=') != std::string::npos) return true;
        return false;
    }

    void inspect(std::string_view line, bool complete) {
        const size_t start = line.find_first_not_of(" \t\r");
        if (start == std::string_view::npos) return;
        line.remove_prefix(start);
        const char c = line.front();
        if (c == 96 || c == '~') {
            size_t n = 1;
            while (n < line.size() && line[n] == c) ++n;
            if (n >= 3) {
                if (!complete) { code = true; return; }
                if (!fence) {
                    fence = c;
                    fence_len = n;
                    raw = false;
                } else if (fence == c && n >= fence_len &&
                           line.find_first_not_of(" \t\r", n) == std::string_view::npos) {
                    fence = 0;
                    fence_len = 0;
                }
                code = fence != 0;
                return;
            }
        }
        if (!fence && !raw && (complete || line.size() >= 8)) raw = source(line);
        code = fence || raw;
    }

    void update(const std::string & text) {
        if (text.size() < seen) *this = {};
        if (seen == text.size()) return;
        const std::string_view v(text);
        for (size_t i = seen; i < v.size(); ++i) {
            if (v[i] == '\n') {
                inspect(v.substr(line_start, i-line_start), true);
                line_start = i+1;
            }
        }
        seen = v.size();
        if (seen > line_start && seen-line_start <= 256) inspect(v.substr(line_start), false);
    }

    int32_t limit(int32_t load_limit) const {
        return code || load_limit == 0 ? load_limit : 1;
    }
};
