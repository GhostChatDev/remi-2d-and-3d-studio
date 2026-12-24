"""Is the signature of a Mac app whole? Asked without a Mac, and without the program that signed it:
     python3 -I apps/desktop/test/mac_signature.py "Remi Studio.app"
An Apple chip starts no program whose signature does not fit, and a Mac calls such an app "damaged". This reckons every sum again: each page of each program,
Info.plist, the list of all files (CodeResources), and in it each file, each link and each part that is signed for itself. It is no judge about who signed."""
import hashlib, os, plistlib, re, struct, sys

HASHES = {1: ("sha1", 20), 2: ("sha256", 32), 3: ("sha256", 20)}
wrong, count = [], {"programs": 0, "pages": 0, "files": 0, "links": 0, "parts": 0}


def digest(kind, data):
    name, size = HASHES[kind]
    return hashlib.new(name, data).digest()[:size]


def signature(path):
    """(code, {slot: blob}) of a program for one chip."""
    data = open(path, "rb").read()
    if data[:4] != b"\xcf\xfa\xed\xfe":
        return None
    at, commands = 32, struct.unpack_from("<I", data, 16)[0]
    for _ in range(commands):
        command, size = struct.unpack_from("<II", data, at)
        if command == 0x1D:  # LC_CODE_SIGNATURE
            offset, length = struct.unpack_from("<II", data, at + 8)
            blob = data[offset : offset + length]
            magic, _, n = struct.unpack_from(">III", blob, 0)
            assert magic == 0xFADE0CC0, path
            slots = {}
            for i in range(n):
                slot, start = struct.unpack_from(">II", blob, 12 + 8 * i)
                slots[slot] = blob[start : start + struct.unpack_from(">I", blob, start + 4)[0]]
            return data, slots
        at += size
    return data, None


def check_program(path, specials):
    """Every page, and what the signature says of Info.plist and the list. Gives the sums by which others name this program."""
    found = signature(path)
    if not found or not found[1]:
        wrong.append(f"{path}: not signed")
        return []
    data, slots = found
    names = []
    count["programs"] += 1
    for slot in [s for s in slots if s == 0 or 0x1000 <= s < 0x1005]:
        code = slots[slot]
        _, _, version, _, hash_at, _, n_special, n_code, limit = struct.unpack_from(">9I", code, 0)
        size, kind, _, page = struct.unpack_from(">4B", code, 36)
        if version >= 0x20400 and struct.unpack_from(">Q", code, 56)[0]:
            limit = struct.unpack_from(">Q", code, 56)[0]
        for i in range(n_code):
            part = data[i << page : min((i + 1) << page, limit)]
            count["pages"] += 1
            if digest(kind, part) != code[hash_at + i * size : hash_at + (i + 1) * size]:
                wrong.append(f"{path}: page {i} has another sum")
        said = {i: code[hash_at - i * size : hash_at - (i - 1) * size] for i in range(1, n_special + 1)}
        inside = {i: slots[i] for i in (2, 5, 7) if i in slots}
        for i, body in {**specials, **inside}.items():
            if said.get(i, b"") != digest(kind, body):
                wrong.append(f"{path}: the sum of {({1: 'Info.plist', 3: 'CodeResources'}).get(i, i)} is another")
        for i, sum_ in said.items():
            if any(sum_) and i not in specials and i not in inside:
                wrong.append(f"{path}: speaks of a part {i} that is not there")
        names.append(digest(kind, code)[:20])
    return names


def bundle_root(path):
    """(folder of Info.plist, program, folder that is signed)."""
    if path.endswith(".framework"):
        top = os.path.join(path, "Versions", os.readlink(os.path.join(path, "Versions/Current")))
        info = os.path.join(top, "Resources/Info.plist")
        return info, os.path.join(top, plistlib.load(open(info, "rb"))["CFBundleExecutable"]), top
    top = os.path.join(path, "Contents")
    info = os.path.join(top, "Info.plist")
    return info, os.path.join(top, "MacOS", plistlib.load(open(info, "rb"))["CFBundleExecutable"]), top


def check_bundle(path):
    info, program, top = bundle_root(path)
    list_file = os.path.join(top, "_CodeSignature/CodeResources")
    names = check_program(program, {1: open(info, "rb").read(), 3: open(list_file, "rb").read()})
    seal = plistlib.load(open(list_file, "rb"))["files2"]
    for name, entry in seal.items():
        file = os.path.join(top, name)
        if isinstance(entry, dict) and "symlink" in entry:
            count["links"] += 1
            if not os.path.islink(file) or os.readlink(file) != entry["symlink"]:
                wrong.append(f"{file}: is no longer the link that was sealed")
        elif isinstance(entry, dict) and "cdhash" in entry:
            count["parts"] += 1
            inner = check_bundle(file) if os.path.isdir(file) else check_program(file, {})
            if entry["cdhash"] not in inner:
                wrong.append(f"{file}: another one was sealed")
        elif os.path.exists(file):
            count["files"] += 1
            if hashlib.sha256(open(file, "rb").read()).digest() != entry["hash2"]:
                wrong.append(f"{file}: changed after signing")
        elif not (isinstance(entry, dict) and entry.get("optional")):
            wrong.append(f"{file}: sealed, but gone")
    covered = tuple(os.path.join(top, n) + "/" for n, e in seal.items() if isinstance(e, dict) and "cdhash" in e)
    for folder, _, files in os.walk(top):
        for f in files:
            file = os.path.join(folder, f)
            name = os.path.relpath(file, top)
            if name in seal or file.startswith(covered) or file in (program, list_file, info) or re.search(r"(^|/)(\.DS_Store|PkgInfo)$|\.lproj/locversion.plist$", name):
                continue
            wrong.append(f"{file}: nobody sealed it")
    return names


if __name__ == "__main__":
    app = sys.argv[1].rstrip("/")
    check_bundle(app)
    mode = os.stat(bundle_root(app)[1]).st_mode
    if not mode & 0o111:
        wrong.append("the program may not be started")
    print(", ".join(f"{n} {what}" for what, n in count.items()))
    print("\n".join(wrong[:20]) + f"\n{len(wrong)} WRONG" if wrong else "THE SIGNATURE IS WHOLE")
    sys.exit(1 if wrong else 0)
