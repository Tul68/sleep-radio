#!/usr/bin/env python3
"""Build the bundled, offline radio directory and its health report.

Sources (all public, listener-supported services):
  * https://somafm.com/channels.json            channel ids, titles, genres
  * https://api.somafm.com/<id>.pls            real stream URLs for each channel
  * https://stream.radioparadise.com/*         Radio Paradise streams
  * https://de1.api.radio-browser.info/        community station catalogue

The generated JSON is committed as assets/radio_directory.json, so the app can
search and add stations without any network request of its own. Every stream
gets a real HTTP probe (Range GET, audio content type) and the outcome is
written to assets/directory_health.json, which CI checks.

Usage:
  python tool/generate_directory.py            # uses cached upstream data
  python tool/generate_directory.py --probe   # re-probe every stream

Run occasionally to refresh upstream URLs; verify a sample before shipping.
"""

import concurrent.futures
import json
import re
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "radio_directory.json"
HEALTH_OUT = ROOT / "assets" / "directory_health.json"
CACHE = ROOT / ".workbuddy" / "dir-cache"
GENERATED = "2027-01-02"
TARGET_TOTAL = 165
RB_API = "https://de1.api.radio-browser.info/json/stations/search"

# (Radio Browser tag, Chinese label, secondary Chinese label, group)
RB_TAGS = [
    ("ambient", "氛围", "助眠", "relax"),
    ("sleep", "助眠", "白噪音", "relax"),
    ("meditation", "助眠", "氛围", "relax"),
    ("nature", "自然声", "助眠", "relax"),
    ("chillout", "休闲", "助眠", "relax"),
    ("downtempo", "慢拍", "助眠", "relax"),
    ("new age", "氛围", "新世纪", "relax"),
    ("classical", "古典", "轻音乐", "relax"),
    ("piano", "钢琴", "轻音乐", "relax"),
    ("jazz", "爵士", "休闲", "regular"),
    ("smooth jazz", "爵士", "休闲", "relax"),
    ("lounge", "休闲", "爵士", "relax"),
    ("bossa", "爵士", "世界音乐", "regular"),
    ("world", "世界音乐", "休闲", "regular"),
    ("blues", "蓝调", "休闲", "regular"),
    ("folk", "民谣", "轻音乐", "regular"),
    ("acoustic", "民谣", "轻音乐", "relax"),
]
BLOCKLIST = ("erotica", "porn", "xxx", "sex", "adult", "hardcore", "nsfw")

# (Chinese name, pinyin) for each SomaFM channel id.
ZH = {
    "beatblender": ("节拍搅拌机", "jiepai jiaobanji"),
    "brfm": ("黑石沙漠电台", "heishi shamo diantai"),
    "bootliquor": ("牛仔酒馆", "niuzai jiuguan"),
    "bossa": ("巴萨之外", "basa zhiwai"),
    "chillits": ("露营慢调", "luying mandiao"),
    "christmas": ("圣诞休息室", "shengdan xiuxishi"),
    "xmasrocks": ("圣诞摇滚", "shengdan yaogun"),
    "cliqhop": ("智能舞曲", "zhineng wuqu"),
    "covers": ("翻唱精选", "fanchang jingxuan"),
    "darkzone": ("暗区", "anqu"),
    "deepspaceone": ("深空一号", "shenkong yihao"),
    "defcon": ("极客电台", "jike diantai"),
    "deptstore": ("百货商店节日音乐", "baihuo shangdian jieri yinyue"),
    "digitalis": ("数字迷幻", "shuzi mihuan"),
    "doomed": ("暗黑工业", "anhei gongye"),
    "dronezone": ("无人机音景", "wurenji yinjing"),
    "dz2": ("深层无人机音景", "shenceng wurenji yinjing"),
    "dubstep": ("低音回响", "diyin huixiang"),
    "fluid": ("流体节拍", "liuti jiepai"),
    "folkfwd": ("民谣向前", "minyao xiangqian"),
    "groovesalad": ("律动沙拉", "lvdong shala"),
    "groovesalad2": ("律动沙拉 2", "lvdong shala er"),
    "gsclassic": ("律动沙拉 经典", "lvdong shala jingdian"),
    "reggae": ("雷鬼重载", "leigui zhongzai"),
    "illstreet": ("伊利诺伊休息室", "yilinuoyi xiuxishi"),
    "insound": ("复古迷幻流行", "fugu mihuan liuxing"),
    "indiepop": ("独立流行", "duli liuxing"),
    "jollysoul": ("灵魂圣诞", "linghun shengdan"),
    "seventies": ("西海岸七十年代", "xihaian qishi niandai"),
    "lush": ("柔光", "rouguang"),
    "metal": ("金属探测器", "jinshu tanceqi"),
    "missioncontrol": ("任务控制", "renwu kongzhi"),
    "n5md": ("现代氛围作曲", "xiandai fenwei zuoqu"),
    "poptron": ("电子流行", "dianzi liuxing"),
    "secretagent": ("秘密特工", "mimi tegong"),
    "7soul": ("七寸灵魂", "qicun linghun"),
    "sf1033": ("旧金山环境电波", "jiujinshan huanjing dianbo"),
    "sfinsf": ("科幻读书会", "kehuan dushuhui"),
    "scanner": ("旧金山警用电台", "jiujinshan jingyong diantai"),
    "live": ("现场特别节目", "xianchang tebie jiemu"),
    "specials": ("特别精选", "tebie jingxuan"),
    "sonicuniverse": ("声音宇宙", "shengyin yuzhou"),
    "spacestation": ("太空站", "taikongzhan"),
    "suburbsofgoa": ("果阿郊区", "guoa jiaoqu"),
    "synphaera": ("合成氛围", "hecheng fenwei"),
    "thistle": ("凯尔特蓟花", "kaierte jihua"),
    "tikitime": ("提基时光", "tiji shiguang"),
    "thetrip": ("迷幻旅程", "mihuan lvcheng"),
    "u80s": ("地下八十年代", "dixia bashi niandai"),
    "vaporwaves": ("蒸汽波", "zhengqibo"),
    "xmasinfrisko": ("旧金山怪诞圣诞", "jiujinshan guaidan shengdan"),
}

GENRE_TAGS = {
    "ambient": ["助眠", "氛围"],
    "ambient|electronic": ["助眠", "电子"],
    "ambient|industrial": ["氛围", "电子"],
    "ambient|news": ["氛围", "环境音"],
    "chill|live": ["助眠", "氛围"],
    "electronic": ["电子"],
    "electronic|hiphop": ["电子", "节奏"],
    "electronic|alternative": ["电子", "独立"],
    "electronic|specials": ["电子"],
    "alternative": ["独立"],
    "alternative|rock": ["摇滚", "独立"],
    "alternative|electronic": ["电子", "独立"],
    "70s|rock": ["摇滚", "复古"],
    "metal": ["摇滚"],
    "jazz": ["爵士"],
    "lounge": ["休闲", "爵士"],
    "bossanova|world": ["休闲", "世界音乐"],
    "world": ["世界音乐", "休闲"],
    "celtic|world": ["世界音乐", "休闲"],
    "tiki|world": ["世界音乐", "休闲"],
    "folk|alternative": ["民谣", "独立"],
    "reggae": ["雷鬼", "世界音乐"],
    "oldies": ["复古"],
    "holiday": ["节日"],
    "americana": ["民谣", "复古"],
    "eclectic": ["其他"],
    "spoken": ["其他"],
    "live|news": ["其他"],
    "live|specials": ["其他"],
    "specials": ["其他"],
}

RELAX = {
    "chillits", "darkzone", "deepspaceone", "dronezone", "dz2", "fluid",
    "groovesalad", "groovesalad2", "gsclassic", "lush", "missioncontrol",
    "n5md", "spacestation", "synphaera", "suburbsofgoa", "thistle",
    "tikitime", "vaporwaves", "digitalis", "insound", "sf1033",
}

LOW_BITRATE = [
    "dronezone", "dz2", "deepspaceone", "groovesalad", "lush",
    "darkzone", "spacestation", "missioncontrol", "synphaera", "vaporwaves",
]

RP = [
    ("rp-main", "天堂电台 · 精选", "tiantang diantai jingxuan", "Radio Paradise Main",
     "https://stream.radioparadise.com/aac-128", "regular", ["精选", "摇滚"]),
    ("rp-mellow", "天堂电台 · 轻柔", "tiantang diantai qingrou", "Radio Paradise Mellow",
     "https://stream.radioparadise.com/mellow-128", "relax", ["助眠", "轻柔"]),
    ("rp-rock", "天堂电台 · 摇滚", "tiantang diantai yaogun", "Radio Paradise Rock",
     "https://stream.radioparadise.com/rock-128", "regular", ["摇滚"]),
    ("rp-global", "天堂电台 · 世界", "tiantang diantai shijie", "Radio Paradise Global",
     "https://stream.radioparadise.com/global-128", "regular", ["世界音乐"]),
]


def get(url, timeout=25):
    req = urllib.request.Request(url, headers={"User-Agent": "SleepRadio-Directory/1.0"})
    return urllib.request.urlopen(req, timeout=timeout).read().decode("utf-8", "replace")


def cached(name, url):
    CACHE.mkdir(parents=True, exist_ok=True)
    path = CACHE / name
    if path.exists():
        return path.read_text(encoding="utf-8")
    text = get(url)
    path.write_text(text, encoding="utf-8")
    return text


def all_streams(pls_text):
    """Every mirror in a PLS, in the order the broadcaster lists them."""
    return [m.group(1).strip() for m in re.finditer(r"^File\d+=(.+)$", pls_text, re.M)]


def first_stream(pls_text):
    streams = all_streams(pls_text)
    return streams[0] if streams else None


def alternates(primary, *groups, limit=6):
    out, seen = [], {primary}
    for group in groups:
        for url in group:
            if url not in seen and url.startswith("https://"):
                seen.add(url)
                out.append(url)
                if len(out) >= limit:
                    return out
    return out


def rb_candidates():
    """Community catalogue rows, cached after one fetch per tag."""
    path = CACHE / "radio-browser.json"
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))

    def fetch(info):
        tag, label, label2, group = info
        url = f"{RB_API}?tag={urllib.parse.quote(tag)}&limit=40&hidebroken=true&order=votes&reverse=true"
        try:
            return info, json.loads(get(url, timeout=25))
        except Exception as exc:
            print(f"radio-browser {tag}: {exc}", file=sys.stderr)
            return info, []

    merged = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for info, rows in pool.map(fetch, RB_TAGS):
            tag, label, label2, group = info
            for row in rows:
                url = (row.get("url_resolved") or "").strip()
                name = (row.get("name") or "").lstrip("#").strip()
                if (not url.startswith("https://") or row.get("hls") or
                        not name or any(b in name.lower() for b in BLOCKLIST)):
                    continue
                if url not in merged:
                    merged[url] = {
                        "url": url,
                        "name": name[:64],
                        "tags": sorted({label, label2, tag}),
                        "group": group,
                        "bitrate": int(row.get("bitrate") or 128),
                        "votes": int(row.get("votes") or 0),
                        "codec": (row.get("codec") or "").upper(),
                    }
                else:
                    merged[url]["tags"] = sorted(set(merged[url]["tags"] + [label, label2]))
    out = sorted(merged.values(), key=lambda r: (-r["votes"], r["name"]))
    CACHE.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")
    return out


def probe_stream(url):
    req = urllib.request.Request(url, headers={
        "User-Agent": "SleepRadio-Directory/1.0",
        "Range": "bytes=0-1024",
        "Icy-MetaData": "0",
    })
    started = time.time()
    try:
        with urllib.request.urlopen(req, timeout=9) as response:
            content_type = response.headers.get("Content-Type", "")
            response.read(512)
            ok = response.status in (200, 206) and any(
                key in content_type.lower()
                for key in ("audio", "mpeg", "aac", "ogg", "octet-stream")
            )
            return url, {
                "ok": ok,
                "status": response.status,
                "content_type": content_type,
                "latency_ms": round((time.time() - started) * 1000),
            }
    except Exception as exc:
        return url, {"ok": False, "error": str(exc)[:120]}


def probe_all(urls, force=False):
    path = CACHE / "probe.json"
    known = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    pending = [u for u in urls if force or u not in known]
    if pending:
        with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
            for url, result in pool.map(probe_stream, pending):
                known[url] = result
        CACHE.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(known, ensure_ascii=False), encoding="utf-8")
    return {u: known[u] for u in urls if u in known}


def build(force_probe=False):
    channels = json.loads(cached("channels.json", "https://somafm.com/channels.json"))["channels"]

    def fetch(channel):
        cid = channel["id"]
        playlists = channel["playlists"]
        main = next((p for p in playlists
                     if p["format"] == "mp3" and p["quality"] == "highest"), None)
        low = next((p for p in playlists
                    if p["format"] == "aacp" and p["quality"] == "low"), None)
        result = {
            "channel": channel, "main": None, "low": None,
            "main_all": [], "low_all": [],
        }
        if main:
            text = cached(f"{cid}.pls", main["url"])
            result["main"] = first_stream(text)
            result["main_all"] = all_streams(text)
        if low:
            text = cached(f"{cid}-low.pls", low["url"])
            result["low"] = first_stream(text)
            result["low_all"] = all_streams(text)
        return result

    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as pool:
        fetched = list(pool.map(fetch, channels))

    entries = []
    for item in fetched:
        channel = item["channel"]
        cid = channel["id"]
        url = item["main"]
        if not url:
            print(f"skip {cid}: no stream", file=sys.stderr)
            continue
        zh, pinyin = ZH.get(cid, (channel["title"], ""))
        genre = channel["genre"]
        tags = list(GENRE_TAGS.get(genre, ["其他"]))
        tags += [g.replace("|", "/") for g in genre.split("|")]
        bitrate = 128
        m = re.search(r"-(\d+)-mp3$", url)
        if m:
            bitrate = int(m.group(1))
        entries.append({
            "id": f"somafm-{cid}",
            "nameZh": zh,
            "nameEn": channel["title"],
            "pinyin": pinyin,
            "tags": sorted(set(tags)),
            "genre": genre,
            "group": "relax" if cid in RELAX else "regular",
            "url": url,
            "bitrate": bitrate,
            "source": "SomaFM",
            "description": channel["description"],
            "altUrls": alternates(url, item["main_all"][1:], item["low_all"]),
        })
        if cid in LOW_BITRATE and item["low"]:
            entries.append({
                "id": f"somafm-{cid}-low",
                "nameZh": f"{zh} · 低码率",
                "nameEn": f"{channel['title']} (low bitrate)",
                "pinyin": pinyin,
                "tags": sorted(set(tags + ["低码率"])),
                "genre": genre,
                "group": "relax" if cid in RELAX else "regular",
                "url": item["low"],
                "bitrate": 32,
                "source": "SomaFM",
                "description": channel["description"],
                "altUrls": alternates(item["low"], item["low_all"][1:], item["main_all"]),
            })

    for cid, zh, pinyin, en, url, group, tags in RP:
        entries.append({
            "id": cid,
            "nameZh": zh,
            "nameEn": en,
            "pinyin": pinyin,
            "tags": sorted(set(tags + ["听众赞助"])),
            "genre": "eclectic",
            "group": group,
            "url": url,
            "bitrate": 128,
            "source": "Radio Paradise",
            "description": "Listener-supported commercial-free radio.",
            "altUrls": [],
        })

    # Community stations: keep enough probed HTTPS streams to reach a curated
    # catalogue of about 165 entries, still entirely offline at runtime.
    needed = max(0, TARGET_TOTAL - len(entries))
    known_urls = {e["url"] for e in entries}
    known_urls.update(u for e in entries for u in e.get("altUrls", []))
    candidates = [r for r in rb_candidates() if r["url"] not in known_urls][:needed * 3]
    probe_all([r["url"] for r in candidates], force=force_probe)
    cache = CACHE / "probe.json"
    probe_result = json.loads(cache.read_text(encoding="utf-8")) if cache.exists() else {}
    for row in candidates:
        if len(entries) >= TARGET_TOTAL:
            break
        if not probe_result.get(row["url"], {}).get("ok"):
            continue
        slug = re.sub(r"[^a-z0-9]+", "", row["name"].lower())[:24] or "station"
        entries.append({
            "id": f"rb-{slug}-{len(entries)}",
            "nameZh": row["name"],
            "nameEn": row["name"],
            "pinyin": row["name"].lower(),
            "tags": sorted(set(row["tags"] + ["社区电台"])),
            "genre": row["tags"][0] if row["tags"] else "other",
            "group": row["group"],
            "url": row["url"],
            "bitrate": row["bitrate"],
            "source": "Radio Browser",
            "description": f"Community station · {row['codec'] or 'MP3'} · {row['bitrate']} kbps",
            "altUrls": [],
        })

    urls = [e["url"] for e in entries]
    health = probe_all(urls, force=force_probe)
    return {
        "schema": 2,
        "generated": GENERATED,
        "sources": [
            "https://somafm.com/channels.json",
            "https://api.somafm.com/<channel>.pls",
            "https://stream.radioparadise.com/",
            "https://de1.api.radio-browser.info/",
        ],
        "entries": entries,
    }, {
        "schema": 1,
        "generated": GENERATED,
        "probed": len(health),
        "ok": sum(1 for r in health.values() if r.get("ok")),
        "entries": health,
    }


if __name__ == "__main__":
    force = "--probe" in sys.argv
    data, health = build(force_probe=force)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    HEALTH_OUT.write_text(json.dumps(health, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    counts = {}
    for e in data["entries"]:
        counts[e["group"]] = counts.get(e["group"], 0) + 1
    print(f"wrote {OUT} with {len(data['entries'])} entries {counts}")
    print(f"wrote {HEALTH_OUT}: {health['ok']}/{health['probed']} streams reachable")
