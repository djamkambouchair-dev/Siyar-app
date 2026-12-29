"""يستورد نص سير أعلام النبلاء من OpenITI (CC BY-NC-SA 4.0) إلى assets/data/siyar.json"""
import json, re, sys, urllib.request

P = "data/0748Dhahabi/0748Dhahabi.SiyarAclamNubala/0748Dhahabi.SiyarAclamNubala.Shamela0010906-ara1"
URLS = [f"https://raw.githubusercontent.com/OpenITI/0750AH/{b}/{P}{e}"
        for b in ("master", "main") for e in (".mARkdown", ".completed", "")]

def download():
    for u in URLS:
        try:
            print("try", u)
            return urllib.request.urlopen(u, timeout=120).read().decode("utf-8")
        except Exception as ex:
            print(ex)
    sys.exit("لم يتم تنزيل النص")

def clean(s):
    s = re.sub(r"PageV\d+P\d+|\bms\d+\b|@[A-Z]+\d*|%~%", " ", s)
    s = re.sub(r"[#|$~]", " ", s)
    return re.sub(r"\s+", " ", s).strip()

def parse(raw):
    raw = raw.split("#META#Header#End#")[-1]
    out, pending = [], []          # pending: تراجم لم يعرف مجلدها بعد
    cur, group, vol = None, "", 1

    def close():
        if not cur:
            return
        lines = [c for c in (clean(p).replace("*", "").strip() for p in cur["p"]) if c]
        name = cur["n"]
        # عنوان فيه رقم فقط: الاسم في أول سطر
        if re.fullmatch(r"[\d\s\-–.]*", name) and lines:
            name = (name + " " + lines[0][:90]).strip()
        if lines:
            e = {"id": len(out), "t": cur["t"], "n": name[:120], "x": "\n".join(lines), "v": cur["v"]}
            out.append(e)
            if e["v"] is None:
                pending.append(e)

    for line in raw.splitlines():
        if line.startswith("###"):
            close()
            # مقدمات المحققين والفهارس معلّمة بـ PARATEXT أو EDITOR
            if "PARATEXT" in line or "EDITOR" in line:
                cur = None
            else:
                title = clean(line.lstrip("# |$")).replace("*", "").strip()
                if "الطبقة" in title:
                    group = title
                cur = {"t": group, "n": title or "مقدمة", "p": [], "v": None}
        elif cur:
            if line.startswith("~~") and cur["p"]:
                cur["p"][-1] += " " + line[2:]
            elif line.startswith("#"):
                cur["p"].append(line[1:])
        # رمز الصفحة يأتي في نهايتها، فيحدد مجلد ما قبله
        for m in re.finditer(r"PageV(\d+)P", line):
            vol = int(m.group(1)) or vol
            if cur and cur["v"] is None:
                cur["v"] = vol
            for e in pending:
                e["v"] = vol
            pending.clear()
    close()
    for e in pending:
        e["v"] = vol
    return out

if __name__ == "__main__":
    raw = open(sys.argv[1], encoding="utf-8").read() if len(sys.argv) > 1 else download()
    data = parse(raw)
    print("entries:", len(data))
    for e in data[:5] + data[200:205]:
        print(e["t"], "|", e["n"], "|", e["x"][:200])
    if len(data) < 1000:
        print(raw[:4000])
        sys.exit("عدد التراجم قليل: بنية الملف مختلفة، أرسل هذا السجل")
    json.dump(data, open("assets/data/siyar.json", "w", encoding="utf-8"), ensure_ascii=False)
