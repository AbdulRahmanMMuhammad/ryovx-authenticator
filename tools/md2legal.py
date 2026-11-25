import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)


def parse(path):
    items = []
    for line in open(path, encoding="utf-8").read().splitlines():
        if line.strip() == "---" or not line.strip():
            if items and items[-1][2] == "":
                continue
            if items and line.strip() == "":
                items[-1][1] += "\n"
            continue
        if line.startswith("## "):
            items.append([line[3:].strip(), "", ""])
        elif line.startswith("# "):
            items.append([line[2:].strip(), "", "h"])
        else:
            if not items:
                continue
            items[-1][1] += line.strip() + "\n"
    out = []
    for t, b, h in items:
        out.append((t, re.sub(r"\n{2,}", "\n", b).strip(), h == "h"))
    return out


def main():
    d = os.path.join(ROOT, "legal")
    lines = ["const Map<String, List<(String, String, bool)>> legalData = {"]
    for f in sorted(os.listdir(d)):
        if not f.endswith(".md"):
            continue
        lines.append("  '%s': [" % f[:-3])
        for t, b, h in parse(os.path.join(d, f)):
            lines.append("    (r'''%s''', r'''%s''', %s)," % (t, b, "true" if h else "false"))
        lines.append("  ],")
    lines.append("};")
    open(os.path.join(ROOT, "lib", "legal_data.dart"), "w", encoding="utf-8").write("\n".join(lines) + "\n")


if __name__ == "__main__":
    sys.exit(main())
