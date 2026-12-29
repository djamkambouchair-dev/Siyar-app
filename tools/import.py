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
    out, cur, group, vol = [], None, "", 1

    def close():
        if cur:
            x = "\n".join(filter(None, map(clean, cur["p"])))
            if x:
                out.append({"id": len(out), "t": cur["t"], "n": cur["n"], "x": x})

    for line in raw.splitlines():
        m = re.search(r"PageV(\d+)P", line)
        if line.startswith("###"):
            close()
            title = clean(line.lstrip("# |$"))
            if "الطبقة" in title:
                group = title
            cur = {"t": group or f"المجلد {vol}", "n": title[:120] or "مقدمة", "p": []}
        elif cur:
            if line.startswith("~~") and cur["p"]:
                cur["p"][-1] += " " + line[2:]
            elif line.startswith("#"):
                cur["p"].append(line[1:])
        if m:
            vol = int(m.group(1))
    close()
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
