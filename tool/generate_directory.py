#!/usr/bin/env python3
"""Build the bundled, offline radio directory.

Sources (all public, listener-supported services):
  * https://somafm.com/channels.json            channel ids, titles, genres
  * https://api.somafm.com/<id>.pls            real stream URLs for each channel
  * https://stream.radioparadise.com/*         Radio Paradise streams

The generated JSON is committed as assets/radio_directory.json, so the app can
search and add stations without any network request of its own. Run this script
occasionally to refresh upstream stream URLs; verify a sample before shipping.
"""

import concurrent.futures
import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "radio_directory.json"
CACHE = ROOT / ".workbuddy" / "dir-cache"
GENERATED = "2027-01-02"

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


def first_stream(pls_text):
    match = re.search(r"^File1=(.+)$", pls_text, re.M)
    return match.group(1).strip() if match else None


def build():
    channels = json.loads(cached("channels.json", "https://somafm.com/channels.json"))["channels"]

    def fetch(channel):
        cid = channel["id"]
        playlists = channel["playlists"]
        main = next((p for p in playlists
                     if p["format"] == "mp3" and p["quality"] == "highest"), None)
        low = next((p for p in playlists
                    if p["format"] == "aacp" and p["quality"] == "low"), None)
        result = {"channel": channel, "main": None, "low": None}
        if main:
            result["main"] = first_stream(cached(f"{cid}.pls", main["url"]))
        if low:
            result["low"] = first_stream(cached(f"{cid}-low.pls", low["url"]))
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
        })

    return {
        "schema": 1,
        "generated": GENERATED,
        "sources": [
            "https://somafm.com/channels.json",
            "https://api.somafm.com/<channel>.pls",
            "https://stream.radioparadise.com/",
        ],
        "entries": entries,
    }


if __name__ == "__main__":
    data = build()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    counts = {}
    for e in data["entries"]:
        counts[e["group"]] = counts.get(e["group"], 0) + 1
    print(f"wrote {OUT} with {len(data['entries'])} entries {counts}")
